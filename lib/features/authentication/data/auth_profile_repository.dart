// lib/features/authentication/data/auth_profile_repository.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/domain_models.dart';
import '../../../core/utils/password_hasher.dart';
import '../domain/user_profile_models.dart';
import 'persistent_key_value_store.dart';

/// Contract for user-specific authentication, registration persistence,
/// and profile management across Supabase and local persistent storage.
abstract class AuthProfileRepository {
  Future<UserAccountProfile?> restoreSession();

  Future<UserAccountProfile> login({
    required String email,
    required String password,
  });

  Future<UserAccountProfile> loginDemoRole(UserRole role);

  Future<RegistrationResult> registerPatient({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? gender,
    String bloodGroup = 'unknown',
    List<String> allergies = const [],
    List<String> chronicConditions = const [],
    String? emergencyContactName,
    String? emergencyContactPhone,
  });

  Future<RegistrationResult> registerDoctor({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    required String bmdcNumber,
    required String specializationName,
    required String qualifications,
    int experienceYears = 0,
    String? hospitalAffiliation,
    double consultationFee = 0,
    String? bio,
    String? certificateFileName,
    Uint8List? certificateBytes,
  });

  Future<UserAccountProfile> fetchCurrentProfile();

  Future<UserAccountProfile> updatePatientProfile({
    required String fullName,
    String? phoneNumber,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    bool clearGender = false,
    required String bloodGroup,
    required List<String> allergies,
    required List<String> chronicConditions,
    String? emergencyContactName,
    String? emergencyContactPhone,
  });

  Future<UserAccountProfile> updateDoctorProfile({
    required String fullName,
    String? phoneNumber,
    required String specializationName,
    required String qualifications,
    required int experienceYears,
    String? hospitalAffiliation,
    required double consultationFee,
    String? bio,
  });

  Future<void> logout();
}

/// Supabase-backed implementation using `auth.users`, `public.profiles`,
/// `public.patients`, `public.doctors`, and `public.specializations`.
class SupabaseAuthProfileRepository implements AuthProfileRepository {
  final sb.SupabaseClient _client;

  SupabaseAuthProfileRepository(this._client);

  @override
  Future<UserAccountProfile?> restoreSession() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) return null;
    try {
      return await _fetchProfileByUserId(
        userId: currentUser.id,
        email: currentUser.email ?? '',
      );
    } on NotFoundException {
      return null;
    }
  }

  @override
  Future<UserAccountProfile> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthException(
          message: 'Invalid email or password.',
          code: 'INVALID_CREDENTIALS',
        );
      }
      return await _fetchProfileByUserId(
        userId: user.id,
        email: user.email ?? email.trim(),
      );
    } on sb.AuthException catch (e) {
      throw AuthException(message: e.message, code: e.statusCode);
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    } on SocketException {
      throw const NetworkException();
    }
  }

  @override
  Future<UserAccountProfile> loginDemoRole(UserRole role) {
    final email = switch (role) {
      UserRole.patient => 'patient@medbd.com',
      UserRole.doctor => 'doctor@medbd.com',
      UserRole.admin => 'admin@medbd.com',
    };
    return login(email: email, password: 'password123');
  }

  @override
  Future<RegistrationResult> registerPatient({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? gender,
    String bloodGroup = 'unknown',
    List<String> allergies = const [],
    List<String> chronicConditions = const [],
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final cleanPhone = _normalizeNullable(phoneNumber);
    final cleanEmergencyName = _normalizeNullable(emergencyContactName);
    final cleanEmergencyPhone = _normalizeNullable(emergencyContactPhone);
    final dobStr = dateOfBirth != null ? _formatDateOnly(dateOfBirth) : null;

    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'role': 'patient',
          'full_name': fullName.trim(),
          if (cleanPhone != null) 'phone_number': cleanPhone,
          if (dobStr != null) 'date_of_birth': dobStr,
          if (gender != null) 'gender': gender,
          'blood_group': bloodGroup,
          'allergies': allergies,
          'chronic_conditions': chronicConditions,
          if (cleanEmergencyName != null)
            'emergency_contact_name': cleanEmergencyName,
          if (cleanEmergencyPhone != null)
            'emergency_contact_phone': cleanEmergencyPhone,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AuthException(
          message: 'Registration failed. Please try again.',
          code: 'SIGNUP_FAILED',
        );
      }

      final now = DateTime.now();
      if (response.session == null) {
        // Email confirmation enabled: trigger 009 already saved metadata in DB.
        return RegistrationResult(
          requiresEmailVerification: true,
          profile: UserAccountProfile(
            id: user.id,
            email: email.trim(),
            fullName: fullName.trim(),
            phoneNumber: cleanPhone,
            role: UserRole.patient,
            createdAt: now,
            updatedAt: now,
            patientData: PatientProfileData(
              patientRecordId: '',
              dateOfBirth: dateOfBirth,
              gender: gender,
              bloodGroup: bloodGroup,
              allergies: allergies,
              chronicConditions: chronicConditions,
              emergencyContactName: cleanEmergencyName,
              emergencyContactPhone: cleanEmergencyPhone,
            ),
          ),
        );
      }

      // Active session available: ensure profiles & patients tables reflect exact values.
      await _client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone_number': cleanPhone,
      }).eq('id', user.id);

      await _client.from('patients').upsert(
        {
          'profile_id': user.id,
          'date_of_birth': dobStr,
          'gender': gender,
          'blood_group': bloodGroup,
          'allergies': allergies,
          'chronic_conditions': chronicConditions,
          'emergency_contact_name': cleanEmergencyName,
          'emergency_contact_phone': cleanEmergencyPhone,
        },
        onConflict: 'profile_id',
      );

      final savedProfile = await _fetchProfileByUserId(
        userId: user.id,
        email: user.email ?? email.trim(),
      );
      return RegistrationResult(profile: savedProfile);
    } on sb.AuthException catch (e) {
      throw AuthException(message: e.message, code: e.statusCode);
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    } on SocketException {
      throw const NetworkException();
    }
  }

  @override
  Future<RegistrationResult> registerDoctor({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    required String bmdcNumber,
    required String specializationName,
    required String qualifications,
    int experienceYears = 0,
    String? hospitalAffiliation,
    double consultationFee = 0,
    String? bio,
    String? certificateFileName,
    Uint8List? certificateBytes,
  }) async {
    final cleanPhone = _normalizeNullable(phoneNumber);
    final cleanHospital = _normalizeNullable(hospitalAffiliation);
    final cleanBio = _normalizeNullable(bio);

    try {
      final specId = await _resolveSpecializationId(specializationName);

      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'role': 'doctor',
          'full_name': fullName.trim(),
          if (cleanPhone != null) 'phone_number': cleanPhone,
          'bmdc_number': bmdcNumber.trim(),
          'specialization': specializationName.trim(),
          'qualifications': qualifications.trim(),
          'experience_years': experienceYears,
          if (cleanHospital != null) 'hospital_affiliation': cleanHospital,
          'consultation_fee': consultationFee,
          if (cleanBio != null) 'bio': cleanBio,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AuthException(
          message: 'Doctor registration failed. Please try again.',
          code: 'SIGNUP_FAILED',
        );
      }

      final now = DateTime.now();
      if (response.session == null) {
        return RegistrationResult(
          requiresEmailVerification: true,
          profile: UserAccountProfile(
            id: user.id,
            email: email.trim(),
            fullName: fullName.trim(),
            phoneNumber: cleanPhone,
            role: UserRole.doctor,
            createdAt: now,
            updatedAt: now,
            doctorData: DoctorProfileData(
              doctorRecordId: '',
              specializationId: specId,
              specializationName: specializationName.trim(),
              bmdcNumber: bmdcNumber.trim(),
              qualifications: qualifications.trim(),
              experienceYears: experienceYears,
              hospitalAffiliation: cleanHospital,
              consultationFee: consultationFee,
              bio: cleanBio,
              certificateFileName: certificateFileName,
            ),
          ),
        );
      }

      await _client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone_number': cleanPhone,
      }).eq('id', user.id);

      await _client.from('doctors').upsert(
        {
          'profile_id': user.id,
          'specialization_id': specId,
          'bmdc_number': bmdcNumber.trim(),
          'qualifications': qualifications.trim(),
          'experience_years': experienceYears,
          'hospital_affiliation': cleanHospital,
          'bio': cleanBio,
          'consultation_fee': consultationFee,
        },
        onConflict: 'profile_id',
      );

      if (certificateBytes != null &&
          certificateFileName != null &&
          certificateFileName.isNotEmpty) {
        final doctorRow = await _client
            .from('doctors')
            .select('id')
            .eq('profile_id', user.id)
            .maybeSingle();
        final doctorId = doctorRow?['id']?.toString();
        if (doctorId != null && doctorId.isNotEmpty) {
          final storagePath = '$doctorId/$certificateFileName';
          await _client.storage.from('doctor-credentials').uploadBinary(
                storagePath,
                certificateBytes,
                fileOptions: const sb.FileOptions(upsert: true),
              );
          await _client.from('doctor_documents').insert({
            'doctor_id': doctorId,
            'document_type': 'bmdc_certificate',
            'storage_path': storagePath,
            'file_name': certificateFileName,
            'file_size_bytes': certificateBytes.lengthInBytes,
          });
        }
      }

      final savedProfile = await _fetchProfileByUserId(
        userId: user.id,
        email: user.email ?? email.trim(),
      );
      return RegistrationResult(profile: savedProfile);
    } on sb.AuthException catch (e) {
      throw AuthException(message: e.message, code: e.statusCode);
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    } on SocketException {
      throw const NetworkException();
    }
  }

  @override
  Future<UserAccountProfile> fetchCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        message: 'No authenticated session found.',
        code: 'UNAUTHENTICATED',
      );
    }
    return _fetchProfileByUserId(userId: user.id, email: user.email ?? '');
  }

  @override
  Future<UserAccountProfile> updatePatientProfile({
    required String fullName,
    String? phoneNumber,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    bool clearGender = false,
    required String bloodGroup,
    required List<String> allergies,
    required List<String> chronicConditions,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        message: 'Session expired. Please log in again.',
        code: 'UNAUTHENTICATED',
      );
    }

    try {
      await _client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone_number': _normalizeNullable(phoneNumber),
      }).eq('id', user.id);

      await _client.from('patients').upsert(
        {
          'profile_id': user.id,
          'date_of_birth': clearDateOfBirth
              ? null
              : (dateOfBirth != null ? _formatDateOnly(dateOfBirth) : null),
          'gender': clearGender ? null : gender,
          'blood_group': bloodGroup,
          'allergies': allergies,
          'chronic_conditions': chronicConditions,
          'emergency_contact_name': _normalizeNullable(emergencyContactName),
          'emergency_contact_phone': _normalizeNullable(emergencyContactPhone),
        },
        onConflict: 'profile_id',
      );

      return await _fetchProfileByUserId(
        userId: user.id,
        email: user.email ?? '',
      );
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    } on SocketException {
      throw const NetworkException();
    }
  }

  @override
  Future<UserAccountProfile> updateDoctorProfile({
    required String fullName,
    String? phoneNumber,
    required String specializationName,
    required String qualifications,
    required int experienceYears,
    String? hospitalAffiliation,
    required double consultationFee,
    String? bio,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        message: 'Session expired. Please log in again.',
        code: 'UNAUTHENTICATED',
      );
    }

    try {
      final specId = await _resolveSpecializationId(specializationName);

      await _client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone_number': _normalizeNullable(phoneNumber),
      }).eq('id', user.id);

      await _client.from('doctors').update({
        if (specId != null) 'specialization_id': specId,
        'qualifications': qualifications.trim(),
        'experience_years': experienceYears,
        'hospital_affiliation': _normalizeNullable(hospitalAffiliation),
        'consultation_fee': consultationFee,
        'bio': _normalizeNullable(bio),
      }).eq('profile_id', user.id);

      return await _fetchProfileByUserId(
        userId: user.id,
        email: user.email ?? '',
      );
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    } on SocketException {
      throw const NetworkException();
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } on sb.AuthException catch (e) {
      throw AuthException(message: e.message, code: e.statusCode);
    }
  }

  Future<String?> _resolveSpecializationId(String specName) async {
    final trimmed = specName.trim();
    if (trimmed.isEmpty) return null;
    final row = await _client
        .from('specializations')
        .select('id')
        .ilike('name', trimmed)
        .maybeSingle();
    return row?['id']?.toString();
  }

  Future<UserAccountProfile> _fetchProfileByUserId({
    required String userId,
    required String email,
  }) async {
    try {
      final profileRow = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (profileRow == null) {
        throw const NotFoundException(
          message: 'Account profile record was not found.',
          code: 'PROFILE_NOT_FOUND',
        );
      }

      final roleStr = profileRow['role']?.toString() ?? 'patient';
      final role = UserRole.values.firstWhere(
        (r) => r.name == roleStr,
        orElse: () => UserRole.patient,
      );

      PatientProfileData? patientData;
      DoctorProfileData? doctorData;

      if (role == UserRole.patient) {
        final patientRow = await _client
            .from('patients')
            .select()
            .eq('profile_id', userId)
            .maybeSingle();
        if (patientRow != null) {
          patientData = PatientProfileData.fromJson(patientRow);
        }
      } else if (role == UserRole.doctor) {
        final doctorRow = await _client
            .from('doctors')
            .select('*, specializations(name)')
            .eq('profile_id', userId)
            .maybeSingle();
        if (doctorRow != null) {
          doctorData = DoctorProfileData.fromJson(doctorRow);
        }
      }

      return UserAccountProfile(
        id: profileRow['id'].toString(),
        email: email,
        fullName: profileRow['full_name']?.toString() ?? 'MedBD User',
        phoneNumber: profileRow['phone_number']?.toString(),
        role: role,
        avatarUrl: profileRow['avatar_url']?.toString(),
        isActive: profileRow['is_active'] as bool? ?? true,
        createdAt:
            DateTime.tryParse(profileRow['created_at']?.toString() ?? '') ??
                DateTime.now(),
        updatedAt:
            DateTime.tryParse(profileRow['updated_at']?.toString() ?? '') ??
                DateTime.now(),
        patientData: patientData,
        doctorData: doctorData,
      );
    } on sb.PostgrestException catch (e) {
      throw _mapPostgrestError(e);
    }
  }

  AppException _mapPostgrestError(sb.PostgrestException e) {
    if (e.code == '23505') {
      return const AuthException(
        message: 'A record with those unique details (e.g., BMDC number) already exists.',
        code: 'DUPLICATE_RECORD',
      );
    }
    if (e.code == '42501') {
      return const PermissionException(
        message: 'You do not have permission to perform this action.',
        code: 'RLS_DENIED',
      );
    }
    return ServerException(message: e.message, code: e.code);
  }
}

/// Persistent local database implementation backed by [KeyValueStore]
/// (encrypted storage + file backup) so registration, login, session
/// restoration, and profile updates persist across app restarts and logouts
/// even without a live Supabase project configured.
class LocalPersistentAuthProfileRepository implements AuthProfileRepository {
  static const String _accountsStorageKey = 'medbd_local_accounts_v1';
  static const String _activeSessionKey = 'medbd_local_active_uid_v1';

  final KeyValueStore _store;
  final Uuid _uuid;

  LocalPersistentAuthProfileRepository({
    KeyValueStore? store,
    Uuid? uuid,
  })  : _store = store ?? SecureKeyValueStore(),
        _uuid = uuid ?? const Uuid();

  Future<Map<String, _StoredLocalAccount>> _loadAccounts() async {
    final raw = await _store.read(_accountsStorageKey);
    final accounts = <String, _StoredLocalAccount>{};

    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final acc = _StoredLocalAccount.fromJson(
                entry.value as Map<String, dynamic>,
              );
              accounts[acc.profile.id] = acc;
            }
          }
        }
      } catch (_) {
        // Re-seed below if corrupted
      }
    }

    var seededChanged = false;
    for (final demo in _defaultDemoAccounts()) {
      final emailExists = accounts.values.any(
        (a) => a.profile.email.toLowerCase() == demo.profile.email.toLowerCase(),
      );
      if (!accounts.containsKey(demo.profile.id) && !emailExists) {
        accounts[demo.profile.id] = demo;
        seededChanged = true;
      }
    }

    if (seededChanged) {
      await _saveAccounts(accounts);
    }

    return accounts;
  }

  Future<void> _saveAccounts(Map<String, _StoredLocalAccount> accounts) async {
    final payload = <String, dynamic>{};
    for (final entry in accounts.entries) {
      payload[entry.key] = entry.value.toJson();
    }
    await _store.write(_accountsStorageKey, jsonEncode(payload));
  }

  @override
  Future<UserAccountProfile?> restoreSession() async {
    final activeUid = await _store.read(_activeSessionKey);
    if (activeUid == null || activeUid.trim().isEmpty) return null;

    final accounts = await _loadAccounts();
    final account = accounts[activeUid];
    if (account == null) {
      await _store.delete(_activeSessionKey);
      return null;
    }
    return account.profile;
  }

  @override
  Future<UserAccountProfile> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await _loadAccounts();

    _StoredLocalAccount? matched;
    for (final acc in accounts.values) {
      if (acc.profile.email.toLowerCase() == normalizedEmail) {
        matched = acc;
        break;
      }
    }

    if (matched == null ||
        !PasswordHasher.verifyPassword(password, matched.passwordHash)) {
      throw const AuthException(
        message: 'Invalid email or password. Please check your credentials.',
        code: 'INVALID_CREDENTIALS',
      );
    }

    if (!matched.profile.isActive) {
      throw const PermissionException(
        message: 'This account has been deactivated.',
        code: 'ACCOUNT_INACTIVE',
      );
    }

    await _store.write(_activeSessionKey, matched.profile.id);
    return matched.profile;
  }

  @override
  Future<UserAccountProfile> loginDemoRole(UserRole role) async {
    final email = switch (role) {
      UserRole.patient => 'patient@medbd.com',
      UserRole.doctor => 'doctor@medbd.com',
      UserRole.admin => 'admin@medbd.com',
    };

    final accounts = await _loadAccounts();
    for (final acc in accounts.values) {
      if (acc.profile.email.toLowerCase() == email) {
        await _store.write(_activeSessionKey, acc.profile.id);
        return acc.profile;
      }
    }

    throw const NotFoundException(
      message: 'Demo profile not found.',
      code: 'DEMO_NOT_FOUND',
    );
  }

  @override
  Future<RegistrationResult> registerPatient({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? gender,
    String bloodGroup = 'unknown',
    List<String> allergies = const [],
    List<String> chronicConditions = const [],
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = await _loadAccounts();

    final exists = accounts.values.any(
      (a) => a.profile.email.toLowerCase() == normalizedEmail,
    );
    if (exists) {
      throw const AuthException(
        message: 'An account with this email address already exists.',
        code: 'EMAIL_EXISTS',
      );
    }

    final now = DateTime.now();
    final accountId = _uuid.v4();
    final patientRecordId = _uuid.v4();

    final profile = UserAccountProfile(
      id: accountId,
      email: normalizedEmail,
      fullName: fullName.trim(),
      phoneNumber: _normalizeNullable(phoneNumber),
      role: UserRole.patient,
      createdAt: now,
      updatedAt: now,
      patientData: PatientProfileData(
        patientRecordId: patientRecordId,
        dateOfBirth: dateOfBirth,
        gender: gender,
        bloodGroup: bloodGroup,
        allergies: allergies,
        chronicConditions: chronicConditions,
        emergencyContactName: _normalizeNullable(emergencyContactName),
        emergencyContactPhone: _normalizeNullable(emergencyContactPhone),
      ),
    );

    accounts[accountId] = _StoredLocalAccount(
      profile: profile,
      passwordHash: PasswordHasher.hashPassword(password),
    );
    await _saveAccounts(accounts);
    await _store.write(_activeSessionKey, accountId);

    return RegistrationResult(profile: profile);
  }

  @override
  Future<RegistrationResult> registerDoctor({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
    required String bmdcNumber,
    required String specializationName,
    required String qualifications,
    int experienceYears = 0,
    String? hospitalAffiliation,
    double consultationFee = 0,
    String? bio,
    String? certificateFileName,
    Uint8List? certificateBytes,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cleanBmdc = bmdcNumber.trim();
    final accounts = await _loadAccounts();

    if (accounts.values.any(
      (a) => a.profile.email.toLowerCase() == normalizedEmail,
    )) {
      throw const AuthException(
        message: 'An account with this email address already exists.',
        code: 'EMAIL_EXISTS',
      );
    }

    if (accounts.values.any(
      (a) =>
          a.profile.doctorData?.bmdcNumber.toLowerCase() ==
          cleanBmdc.toLowerCase(),
    )) {
      throw const AuthException(
        message: 'This BMDC registration number is already registered.',
        code: 'BMDC_EXISTS',
      );
    }

    final now = DateTime.now();
    final accountId = _uuid.v4();
    final doctorRecordId = _uuid.v4();

    final profile = UserAccountProfile(
      id: accountId,
      email: normalizedEmail,
      fullName: fullName.trim(),
      phoneNumber: _normalizeNullable(phoneNumber),
      role: UserRole.doctor,
      createdAt: now,
      updatedAt: now,
      doctorData: DoctorProfileData(
        doctorRecordId: doctorRecordId,
        specializationName: specializationName.trim(),
        bmdcNumber: cleanBmdc,
        qualifications: qualifications.trim(),
        experienceYears: experienceYears,
        hospitalAffiliation: _normalizeNullable(hospitalAffiliation),
        consultationFee: consultationFee,
        bio: _normalizeNullable(bio),
        verificationStatus: VerificationStatus.pending,
        certificateFileName: certificateFileName,
      ),
    );

    accounts[accountId] = _StoredLocalAccount(
      profile: profile,
      passwordHash: PasswordHasher.hashPassword(password),
    );
    await _saveAccounts(accounts);
    await _store.write(_activeSessionKey, accountId);

    return RegistrationResult(profile: profile);
  }

  @override
  Future<UserAccountProfile> fetchCurrentProfile() async {
    final profile = await restoreSession();
    if (profile == null) {
      throw const AuthException(
        message: 'No active authenticated account.',
        code: 'UNAUTHENTICATED',
      );
    }
    return profile;
  }

  @override
  Future<UserAccountProfile> updatePatientProfile({
    required String fullName,
    String? phoneNumber,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    bool clearGender = false,
    required String bloodGroup,
    required List<String> allergies,
    required List<String> chronicConditions,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final activeUid = await _store.read(_activeSessionKey);
    if (activeUid == null || activeUid.trim().isEmpty) {
      throw const AuthException(
        message: 'Session expired. Please log in again.',
        code: 'UNAUTHENTICATED',
      );
    }

    final accounts = await _loadAccounts();
    final existing = accounts[activeUid];
    if (existing == null) {
      throw const NotFoundException(
        message: 'Account not found.',
        code: 'PROFILE_NOT_FOUND',
      );
    }

    final currentPatient = existing.profile.patientData ??
        PatientProfileData(patientRecordId: _uuid.v4());

    final updatedProfile = existing.profile.copyWith(
      fullName: fullName.trim(),
      phoneNumber: _normalizeNullable(phoneNumber),
      clearPhoneNumber: _normalizeNullable(phoneNumber) == null,
      updatedAt: DateTime.now(),
      patientData: currentPatient.copyWith(
        dateOfBirth: dateOfBirth,
        clearDateOfBirth: clearDateOfBirth,
        gender: gender,
        clearGender: clearGender,
        bloodGroup: bloodGroup,
        allergies: allergies,
        chronicConditions: chronicConditions,
        emergencyContactName: _normalizeNullable(emergencyContactName),
        clearEmergencyContactName:
            _normalizeNullable(emergencyContactName) == null,
        emergencyContactPhone: _normalizeNullable(emergencyContactPhone),
        clearEmergencyContactPhone:
            _normalizeNullable(emergencyContactPhone) == null,
      ),
    );

    accounts[activeUid] = _StoredLocalAccount(
      profile: updatedProfile,
      passwordHash: existing.passwordHash,
    );
    await _saveAccounts(accounts);
    return updatedProfile;
  }

  @override
  Future<UserAccountProfile> updateDoctorProfile({
    required String fullName,
    String? phoneNumber,
    required String specializationName,
    required String qualifications,
    required int experienceYears,
    String? hospitalAffiliation,
    required double consultationFee,
    String? bio,
  }) async {
    final activeUid = await _store.read(_activeSessionKey);
    if (activeUid == null || activeUid.trim().isEmpty) {
      throw const AuthException(
        message: 'Session expired. Please log in again.',
        code: 'UNAUTHENTICATED',
      );
    }

    final accounts = await _loadAccounts();
    final existing = accounts[activeUid];
    if (existing == null) {
      throw const NotFoundException(
        message: 'Account not found.',
        code: 'PROFILE_NOT_FOUND',
      );
    }

    final currentDoctor = existing.profile.doctorData ??
        DoctorProfileData(
          doctorRecordId: _uuid.v4(),
          bmdcNumber: 'A-00000',
          qualifications: qualifications,
        );

    final updatedProfile = existing.profile.copyWith(
      fullName: fullName.trim(),
      phoneNumber: _normalizeNullable(phoneNumber),
      clearPhoneNumber: _normalizeNullable(phoneNumber) == null,
      updatedAt: DateTime.now(),
      doctorData: currentDoctor.copyWith(
        specializationName: specializationName.trim(),
        qualifications: qualifications.trim(),
        experienceYears: experienceYears,
        hospitalAffiliation: _normalizeNullable(hospitalAffiliation),
        consultationFee: consultationFee,
        bio: _normalizeNullable(bio),
      ),
    );

    accounts[activeUid] = _StoredLocalAccount(
      profile: updatedProfile,
      passwordHash: existing.passwordHash,
    );
    await _saveAccounts(accounts);
    return updatedProfile;
  }

  @override
  Future<void> logout() async {
    await _store.delete(_activeSessionKey);
  }

  List<_StoredLocalAccount> _defaultDemoAccounts() {
    final now = DateTime(2026, 1, 1);
    final demoPasswordHash = PasswordHasher.hashPassword('password123');
    return [
      _StoredLocalAccount(
        passwordHash: demoPasswordHash,
        profile: UserAccountProfile(
          id: 'demo-patient-001',
          email: 'patient@medbd.com',
          fullName: 'Rahim Chowdhury',
          phoneNumber: '+8801712345678',
          role: UserRole.patient,
          createdAt: now,
          updatedAt: now,
          patientData: PatientProfileData(
            patientRecordId: 'pat-001',
            dateOfBirth: DateTime(1998, 5, 14),
            gender: 'male',
            bloodGroup: 'B+',
            allergies: const ['Dust Mites'],
            chronicConditions: const ['Seasonal Allergic Rhinitis'],
            emergencyContactName: 'Karim Chowdhury',
            emergencyContactPhone: '+8801812345678',
          ),
        ),
      ),
      _StoredLocalAccount(
        passwordHash: demoPasswordHash,
        profile: UserAccountProfile(
          id: 'demo-doctor-001',
          email: 'doctor@medbd.com',
          fullName: 'Dr. Ahmed Hossain',
          phoneNumber: '+8801711002233',
          role: UserRole.doctor,
          createdAt: now,
          updatedAt: now,
          doctorData: const DoctorProfileData(
            doctorRecordId: 'doc-001',
            specializationName: 'Cardiology',
            bmdcNumber: 'A-28491',
            qualifications: 'MBBS, MD (Cardiology)',
            experienceYears: 12,
            hospitalAffiliation: 'National Heart Foundation Hospital, Dhaka',
            consultationFee: 800,
            bio: 'Senior Consultant Cardiologist specializing in interventional cardiology and preventive heart care.',
            verificationStatus: VerificationStatus.approved,
            averageRating: 4.9,
            totalReviews: 248,
          ),
        ),
      ),
      _StoredLocalAccount(
        passwordHash: demoPasswordHash,
        profile: UserAccountProfile(
          id: 'demo-admin-001',
          email: 'admin@medbd.com',
          fullName: 'MedBD Administrator',
          phoneNumber: '+8801700000000',
          role: UserRole.admin,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    ];
  }
}

class _StoredLocalAccount {
  final UserAccountProfile profile;
  final String passwordHash;

  const _StoredLocalAccount({
    required this.profile,
    required this.passwordHash,
  });

  Map<String, dynamic> toJson() {
    return {
      'profile': profile.toJson(),
      'password_hash': passwordHash,
    };
  }

  factory _StoredLocalAccount.fromJson(Map<String, dynamic> json) {
    return _StoredLocalAccount(
      profile: UserAccountProfile.fromJson(
        json['profile'] as Map<String, dynamic>,
      ),
      passwordHash: json['password_hash']?.toString() ?? '',
    );
  }
}

String? _normalizeNullable(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String _formatDateOnly(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
