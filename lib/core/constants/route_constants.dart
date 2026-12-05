// lib/core/constants/route_constants.dart
class RouteConstants {
  RouteConstants._();

  // Auth Routes
  static const String splash = '/';
  static const String login = '/login';
  static const String registerType = '/register-type';
  static const String registerPatient = '/register/patient';
  static const String registerDoctor = '/register/doctor';
  static const String doctorPending = '/doctor/pending';

  // Patient Routes
  static const String patientHome = '/patient/home';
  static const String doctorDirectory = '/patient/doctors';
  static const String doctorDetails = '/patient/doctor'; // + /:id
  static const String specializationCategory = '/patient/category/:categoryName';
  static const String aiHealthChatbot = '/patient/chatbot';
  static const String bookSlot = '/patient/doctor/:id/book';
  static const String bookingSuccess = '/patient/booking-success';
  static const String patientAppointments = '/patient/appointments';
  static const String consultationRoom = '/consultation/:id';
  static const String emrTimeline = '/patient/emr';
  static const String prescriptionList = '/patient/prescriptions';
  static const String prescriptionDetail = '/prescription/:id';
  static const String patientProfile = '/patient/profile';
  static const String editPatientProfile = '/patient/profile/edit';

  // Doctor Routes
  static const String doctorHome = '/doctor/home';
  static const String doctorSchedule = '/doctor/schedule';
  static const String writePrescription = '/doctor/consultation/:id/prescription';
  static const String doctorProfile = '/doctor/profile';
  static const String editDoctorProfile = '/doctor/profile/edit';

  // Admin Routes
  static const String adminHome = '/admin/home';
  static const String doctorVerificationQueue = '/admin/verifications';
  static const String doctorCredentialReview = '/admin/verification/:id';
  static const String adminSpecializations = '/admin/specializations';
}
