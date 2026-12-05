// lib/features/authentication/presentation/providers/auth_provider.dart
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/models/domain_models.dart';
import '../../data/auth_profile_repository.dart';
import '../../domain/user_profile_models.dart';

final authRepositoryProvider = Provider<AuthProfileRepository>((ref) {
  final client = SupabaseConfig.clientOrNull;
  if (client != null) {
    return SupabaseAuthProfileRepository(client);
  }
  return LocalPersistentAuthProfileRepository();
});

class AuthState {
  final bool isInitialized;
  final bool isLoading;
  final UserAccountProfile? user;
  final String? errorMessage;

  const AuthState({
    this.isInitialized = false,
    this.isLoading = false,
    this.user,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    UserAccountProfile? user,
    bool clearUser = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  AuthProfileRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() => const AuthState();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<UserAccountProfile?> restoreSession() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final restoredUser = await _repository.restoreSession();
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        user: restoredUser,
        clearUser: restoredUser == null,
      );
      return restoredUser;
    } on AppException catch (e) {
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        clearUser: true,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        clearUser: true,
      );
      return null;
    }
  }

  Future<UserAccountProfile?> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repository.login(
        email: email,
        password: password,
      );
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        user: profile,
      );
      return profile;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return null;
    }
  }

  Future<UserAccountProfile?> loginDemoRole(UserRole role) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repository.loginDemoRole(role);
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        user: profile,
      );
      return profile;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to open demo profile.',
      );
      return null;
    }
  }

  Future<RegistrationResult?> registerPatient({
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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repository.registerPatient(
        fullName: fullName,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
        gender: gender,
        bloodGroup: bloodGroup,
        allergies: allergies,
        chronicConditions: chronicConditions,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        user: result.requiresEmailVerification ? null : result.profile,
        clearUser: result.requiresEmailVerification,
      );
      return result;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Registration failed. Please try again.',
      );
      return null;
    }
  }

  Future<RegistrationResult?> registerDoctor({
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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repository.registerDoctor(
        fullName: fullName,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
        bmdcNumber: bmdcNumber,
        specializationName: specializationName,
        qualifications: qualifications,
        experienceYears: experienceYears,
        hospitalAffiliation: hospitalAffiliation,
        consultationFee: consultationFee,
        bio: bio,
        certificateFileName: certificateFileName,
        certificateBytes: certificateBytes,
      );
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        user: result.requiresEmailVerification ? null : result.profile,
        clearUser: result.requiresEmailVerification,
      );
      return result;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Doctor registration failed. Please try again.',
      );
      return null;
    }
  }

  Future<bool> updatePatientProfile({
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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _repository.updatePatientProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
        clearDateOfBirth: clearDateOfBirth,
        gender: gender,
        clearGender: clearGender,
        bloodGroup: bloodGroup,
        allergies: allergies,
        chronicConditions: chronicConditions,
        emergencyContactName: emergencyContactName,
        emergencyContactPhone: emergencyContactPhone,
      );
      state = state.copyWith(
        isLoading: false,
        user: updated,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update profile. Please try again.',
      );
      return false;
    }
  }

  Future<bool> updateDoctorProfile({
    required String fullName,
    String? phoneNumber,
    required String specializationName,
    required String qualifications,
    required int experienceYears,
    String? hospitalAffiliation,
    required double consultationFee,
    String? bio,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _repository.updateDoctorProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
        specializationName: specializationName,
        qualifications: qualifications,
        experienceYears: experienceYears,
        hospitalAffiliation: hospitalAffiliation,
        consultationFee: consultationFee,
        bio: bio,
      );
      state = state.copyWith(
        isLoading: false,
        user: updated,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update doctor profile. Please try again.',
      );
      return false;
    }
  }

  Future<void> refreshProfile() async {
    try {
      final refreshed = await _repository.fetchCurrentProfile();
      state = state.copyWith(user: refreshed, clearError: true);
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.logout();
    } finally {
      state = const AuthState(isInitialized: true, isLoading: false);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
