// lib/features/authentication/domain/user_profile_models.dart
import '../../../core/models/domain_models.dart';

/// Patient-specific baseline health profile mapped 1-to-1 with `public.patients`.
class PatientProfileData {
  final String patientRecordId;
  final DateTime? dateOfBirth;
  final String? gender; // 'male', 'female', 'other', 'prefer_not_to_say'
  final String bloodGroup; // 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'unknown'
  final List<String> allergies;
  final List<String> chronicConditions;
  final String? emergencyContactName;
  final String? emergencyContactPhone;

  const PatientProfileData({
    required this.patientRecordId,
    this.dateOfBirth,
    this.gender,
    this.bloodGroup = 'unknown',
    this.allergies = const [],
    this.chronicConditions = const [],
    this.emergencyContactName,
    this.emergencyContactPhone,
  });

  int? get ageYears {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    var age = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  String get genderLabel {
    switch (gender) {
      case 'male':
        return 'Male';
      case 'female':
        return 'Female';
      case 'other':
        return 'Other';
      case 'prefer_not_to_say':
        return 'Prefer not to say';
      default:
        return 'Not specified';
    }
  }

  PatientProfileData copyWith({
    String? patientRecordId,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? gender,
    bool clearGender = false,
    String? bloodGroup,
    List<String>? allergies,
    List<String>? chronicConditions,
    String? emergencyContactName,
    bool clearEmergencyContactName = false,
    String? emergencyContactPhone,
    bool clearEmergencyContactPhone = false,
  }) {
    return PatientProfileData(
      patientRecordId: patientRecordId ?? this.patientRecordId,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      gender: clearGender ? null : (gender ?? this.gender),
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      chronicConditions: chronicConditions ?? this.chronicConditions,
      emergencyContactName: clearEmergencyContactName
          ? null
          : (emergencyContactName ?? this.emergencyContactName),
      emergencyContactPhone: clearEmergencyContactPhone
          ? null
          : (emergencyContactPhone ?? this.emergencyContactPhone),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': patientRecordId,
      'date_of_birth': dateOfBirth != null
          ? '${dateOfBirth!.year.toString().padLeft(4, '0')}-${dateOfBirth!.month.toString().padLeft(2, '0')}-${dateOfBirth!.day.toString().padLeft(2, '0')}'
          : null,
      'gender': gender,
      'blood_group': bloodGroup,
      'allergies': allergies,
      'chronic_conditions': chronicConditions,
      'emergency_contact_name': emergencyContactName,
      'emergency_contact_phone': emergencyContactPhone,
    };
  }

  factory PatientProfileData.fromJson(Map<String, dynamic> json) {
    final dobRaw = json['date_of_birth']?.toString();
    return PatientProfileData(
      patientRecordId: json['id']?.toString() ?? '',
      dateOfBirth: dobRaw != null && dobRaw.isNotEmpty
          ? DateTime.tryParse(dobRaw)
          : null,
      gender: json['gender']?.toString(),
      bloodGroup: json['blood_group']?.toString() ?? 'unknown',
      allergies: (json['allergies'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const [],
      chronicConditions: (json['chronic_conditions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const [],
      emergencyContactName: json['emergency_contact_name']?.toString(),
      emergencyContactPhone: json['emergency_contact_phone']?.toString(),
    );
  }
}

/// Doctor-specific professional profile mapped 1-to-1 with `public.doctors`.
class DoctorProfileData {
  final String doctorRecordId;
  final String? specializationId;
  final String specializationName;
  final String bmdcNumber;
  final String qualifications;
  final int experienceYears;
  final String? hospitalAffiliation;
  final String? bio;
  final double consultationFee;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final String? certificateFileName;
  final double averageRating;
  final int totalReviews;

  const DoctorProfileData({
    required this.doctorRecordId,
    this.specializationId,
    this.specializationName = 'General Practice',
    required this.bmdcNumber,
    required this.qualifications,
    this.experienceYears = 0,
    this.hospitalAffiliation,
    this.bio,
    this.consultationFee = 0,
    this.verificationStatus = VerificationStatus.pending,
    this.rejectionReason,
    this.certificateFileName,
    this.averageRating = 0.0,
    this.totalReviews = 0,
  });

  DoctorProfileData copyWith({
    String? doctorRecordId,
    String? specializationId,
    String? specializationName,
    String? bmdcNumber,
    String? qualifications,
    int? experienceYears,
    String? hospitalAffiliation,
    String? bio,
    double? consultationFee,
    VerificationStatus? verificationStatus,
    String? rejectionReason,
    String? certificateFileName,
    double? averageRating,
    int? totalReviews,
  }) {
    return DoctorProfileData(
      doctorRecordId: doctorRecordId ?? this.doctorRecordId,
      specializationId: specializationId ?? this.specializationId,
      specializationName: specializationName ?? this.specializationName,
      bmdcNumber: bmdcNumber ?? this.bmdcNumber,
      qualifications: qualifications ?? this.qualifications,
      experienceYears: experienceYears ?? this.experienceYears,
      hospitalAffiliation: hospitalAffiliation ?? this.hospitalAffiliation,
      bio: bio ?? this.bio,
      consultationFee: consultationFee ?? this.consultationFee,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      certificateFileName: certificateFileName ?? this.certificateFileName,
      averageRating: averageRating ?? this.averageRating,
      totalReviews: totalReviews ?? this.totalReviews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': doctorRecordId,
      'specialization_id': specializationId,
      'specialization_name': specializationName,
      'bmdc_number': bmdcNumber,
      'qualifications': qualifications,
      'experience_years': experienceYears,
      'hospital_affiliation': hospitalAffiliation,
      'bio': bio,
      'consultation_fee': consultationFee,
      'verification_status': verificationStatus.name,
      'rejection_reason': rejectionReason,
      'certificate_file_name': certificateFileName,
      'average_rating': averageRating,
      'total_reviews': totalReviews,
    };
  }

  factory DoctorProfileData.fromJson(Map<String, dynamic> json) {
    final specRel = json['specializations'];
    String specName = json['specialization_name']?.toString() ?? 'General Practice';
    if (specRel is Map<String, dynamic> && specRel['name'] != null) {
      specName = specRel['name'].toString();
    }

    final statusRaw = json['verification_status']?.toString() ?? 'pending';
    final status = VerificationStatus.values.firstWhere(
      (e) => e.name == statusRaw,
      orElse: () => VerificationStatus.pending,
    );

    return DoctorProfileData(
      doctorRecordId: json['id']?.toString() ?? '',
      specializationId: json['specialization_id']?.toString(),
      specializationName: specName,
      bmdcNumber: json['bmdc_number']?.toString() ?? '',
      qualifications: json['qualifications']?.toString() ?? '',
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 0,
      hospitalAffiliation: json['hospital_affiliation']?.toString(),
      bio: json['bio']?.toString(),
      consultationFee: (json['consultation_fee'] as num?)?.toDouble() ?? 0,
      verificationStatus: status,
      rejectionReason: json['rejection_reason']?.toString(),
      certificateFileName: json['certificate_file_name']?.toString(),
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Unified authenticated user account profile combining `auth.users`,
/// `public.profiles`, and role-specific `public.patients` or `public.doctors`.
class UserAccountProfile {
  final String id; // Matches auth.users.id and public.profiles.id
  final String email;
  final String fullName;
  final String? phoneNumber;
  final UserRole role;
  final String? avatarUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final PatientProfileData? patientData;
  final DoctorProfileData? doctorData;

  const UserAccountProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    required this.role,
    this.avatarUrl,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.patientData,
    this.doctorData,
  });

  String get firstName {
    final cleaned = fullName.replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '').trim();
    if (cleaned.isEmpty) return 'There';
    return cleaned.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final cleaned = fullName.replaceFirst(RegExp(r'^Dr\.\s*', caseSensitive: false), '').trim();
    if (cleaned.isEmpty) return 'U';
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  UserAccountProfile copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    bool clearPhoneNumber = false,
    UserRole? role,
    String? avatarUrl,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    PatientProfileData? patientData,
    DoctorProfileData? doctorData,
  }) {
    return UserAccountProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: clearPhoneNumber ? null : (phoneNumber ?? this.phoneNumber),
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      patientData: patientData ?? this.patientData,
      doctorData: doctorData ?? this.doctorData,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'phone_number': phoneNumber,
      'role': role.name,
      'avatar_url': avatarUrl,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'patient_data': patientData?.toJson(),
      'doctor_data': doctorData?.toJson(),
    };
  }

  factory UserAccountProfile.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role']?.toString() ?? 'patient';
    final role = UserRole.values.firstWhere(
      (r) => r.name == roleStr,
      orElse: () => UserRole.patient,
    );

    final patientMap = json['patient_data'];
    final doctorMap = json['doctor_data'];

    return UserAccountProfile(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'MedBD User',
      phoneNumber: json['phone_number']?.toString(),
      role: role,
      avatarUrl: json['avatar_url']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
      patientData: patientMap is Map<String, dynamic>
          ? PatientProfileData.fromJson(patientMap)
          : null,
      doctorData: doctorMap is Map<String, dynamic>
          ? DoctorProfileData.fromJson(doctorMap)
          : null,
    );
  }
}

/// Outcome returned by registration to distinguish immediate login from
/// Supabase projects that require email confirmation first.
class RegistrationResult {
  final UserAccountProfile profile;
  final bool requiresEmailVerification;

  const RegistrationResult({
    required this.profile,
    this.requiresEmailVerification = false,
  });
}
