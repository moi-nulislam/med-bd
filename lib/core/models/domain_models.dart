// lib/core/models/domain_models.dart
import 'dart:typed_data';

enum UserRole { patient, doctor, admin }
enum AppointmentStatus { booked, inProgress, completed, cancelled }
enum VerificationStatus { pending, approved, rejected }
enum RecordCategory { labReport, imaging, prescription, dischargeSummary, other }

class SpecializationModel {
  final String id;
  final String name;
  final String icon;
  final String description;
  final int doctorCount;

  const SpecializationModel({
    required this.id,
    required this.name,
    required this.icon,
    this.description = '',
    this.doctorCount = 0,
  });
}

class DoctorModel {
  final String id;
  final String name;
  final String specialization;
  final String qualifications;
  final String hospital;
  final int experienceYears;
  final double consultationFee;
  final double rating;
  final int totalReviews;
  final String bmdcNumber;
  final String bio;
  final String avatarUrl;
  final VerificationStatus verificationStatus;
  final List<String> availableDays;

  const DoctorModel({
    required this.id,
    required this.name,
    required this.specialization,
    required this.qualifications,
    required this.hospital,
    required this.experienceYears,
    required this.consultationFee,
    required this.rating,
    required this.totalReviews,
    required this.bmdcNumber,
    required this.bio,
    this.avatarUrl = '',
    this.verificationStatus = VerificationStatus.approved,
    this.availableDays = const ['Sat', 'Sun', 'Mon', 'Tue', 'Wed'],
  });
}

class AppointmentModel {
  final String id;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  final String patientId;
  final String patientName;
  final DateTime scheduledAt;
  final AppointmentStatus status;
  final double fee;
  final String symptoms;

  const AppointmentModel({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.patientId,
    required this.patientName,
    required this.scheduledAt,
    required this.status,
    required this.fee,
    this.symptoms = '',
  });
}

class PrescriptionItemModel {
  final String medicineName;
  final String dosage;
  final String frequency;
  final String duration;
  final String instructions;

  const PrescriptionItemModel({
    required this.medicineName,
    required this.dosage,
    required this.frequency,
    required this.duration,
    required this.instructions,
  });
}

class PrescriptionModel {
  final String id;
  final String appointmentId;
  final String doctorName;
  final String doctorSpecialization;
  final String bmdcNumber;
  final String patientName;
  final int patientAge;
  final String patientGender;
  final DateTime issuedAt;
  final String diagnosis;
  final String generalAdvice;
  final DateTime? followUpDate;
  final List<PrescriptionItemModel> items;

  const PrescriptionModel({
    required this.id,
    required this.appointmentId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.bmdcNumber,
    required this.patientName,
    required this.patientAge,
    required this.patientGender,
    required this.issuedAt,
    required this.diagnosis,
    required this.generalAdvice,
    this.followUpDate,
    required this.items,
  });
}

class TestParameter {
  final String name;
  final String value;
  final String unit;
  final String normalRange;
  final bool isAbnormal;

  const TestParameter({
    required this.name,
    required this.value,
    required this.unit,
    required this.normalRange,
    this.isAbnormal = false,
  });
}

class MedicalRecordModel {
  final String id;
  final String title;
  final RecordCategory category;
  final DateTime date;
  final String doctorName;
  final String doctorSpecialization;
  final String doctorHospital;
  final String patientName;
  final int patientAge;
  final String patientGender;
  final String patientBloodGroup;
  final String medicalHistory;
  final String diagnosis;
  final List<String> prescriptions;
  final List<TestParameter> testParameters;
  final String clinicalSummary;
  final String fileUrl;

  const MedicalRecordModel({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.doctorName,
    this.doctorSpecialization = 'Clinical Medicine',
    this.doctorHospital = 'MedBD Central Healthcare Network',
    this.patientName = 'Rahim Chowdhury',
    this.patientAge = 28,
    this.patientGender = 'Male',
    this.patientBloodGroup = 'B+',
    this.medicalHistory = 'No known drug allergies. Seasonal allergic rhinitis.',
    this.diagnosis = 'Normal clinical findings. Preventive monitoring.',
    this.prescriptions = const [],
    this.testParameters = const [],
    this.clinicalSummary = 'Standard clinical evaluation performed.',
    this.fileUrl = '',
  });
}

class ChatMessageModel {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isEmergency;
  final String? emergencyHotline;
  final List<DoctorModel> recommendedDoctors;
  final String? suggestedSpecialization;
  final List<String> suggestedQuestions;
  final Uint8List? imageBytes;
  final String? imageName;
  final String? detectedCategory;
  final String? imageAnalysisSummary;
  final String? reportUrl;
  final String? confidenceScore;
  final String? severityLevel;
  final String? imageQualityNote;
  final List<Map<String, String>> topPredictions;

  const ChatMessageModel({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isEmergency = false,
    this.emergencyHotline,
    this.recommendedDoctors = const [],
    this.suggestedSpecialization,
    this.suggestedQuestions = const [],
    this.imageBytes,
    this.imageName,
    this.detectedCategory,
    this.imageAnalysisSummary,
    this.reportUrl,
    this.confidenceScore,
    this.severityLevel,
    this.imageQualityNote,
    this.topPredictions = const [],
  });
}
