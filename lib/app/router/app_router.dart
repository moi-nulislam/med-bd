// lib/app/router/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_constants.dart';
import '../../features/authentication/presentation/screens/auth_screens.dart';
import '../../features/patient/presentation/screens/patient_screens.dart';
import '../../features/patient/presentation/screens/specialization_category_screen.dart';
import '../../features/doctor/presentation/screens/doctor_screens.dart';
import '../../features/admin/presentation/screens/admin_screens.dart';
import '../../features/consultations/presentation/screens/consultation_room_screen.dart';
import '../../features/consultations/presentation/screens/ai_health_chatbot_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: RouteConstants.splash,
  routes: [
    // AUTH ROUTES
    GoRoute(
      path: RouteConstants.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: RouteConstants.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: RouteConstants.registerType,
      builder: (context, state) => const RegisterTypeScreen(),
    ),
    GoRoute(
      path: RouteConstants.registerPatient,
      builder: (context, state) => const PatientRegisterScreen(),
    ),
    GoRoute(
      path: RouteConstants.registerDoctor,
      builder: (context, state) => const DoctorRegisterScreen(),
    ),
    GoRoute(
      path: RouteConstants.doctorPending,
      builder: (context, state) => const DoctorPendingScreen(),
    ),

    // CONSULTATION ROOM (Direct Fullscreen)
    GoRoute(
      path: RouteConstants.consultationRoom,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'apt-001';
        return ConsultationRoomScreen(appointmentId: id);
      },
    ),

    // AI HEALTHCARE CHATBOT (Fullscreen conversational interface)
    GoRoute(
      path: RouteConstants.aiHealthChatbot,
      builder: (context, state) => const AiHealthChatbotScreen(),
    ),

    // PATIENT SHELL
    ShellRoute(
      builder: (context, state, child) => PatientMainShell(child: child),
      routes: [
        GoRoute(
          path: RouteConstants.patientHome,
          builder: (context, state) => const PatientDashboardScreen(),
        ),
        GoRoute(
          path: RouteConstants.doctorDirectory,
          builder: (context, state) => const DoctorDirectoryScreen(),
        ),
        GoRoute(
          path: RouteConstants.patientAppointments,
          builder: (context, state) => const PatientAppointmentsScreen(),
        ),
        GoRoute(
          path: RouteConstants.emrTimeline,
          builder: (context, state) => const EMRTimelineScreen(),
        ),
        GoRoute(
          path: RouteConstants.patientProfile,
          builder: (context, state) => const PatientProfileScreen(),
        ),
      ],
    ),

    // PATIENT SUB-SCREENS
    GoRoute(
      path: RouteConstants.specializationCategory,
      builder: (context, state) {
        final categoryName = state.pathParameters['categoryName'] ?? 'General Practice';
        return SpecializationCategoryScreen(categoryName: categoryName);
      },
    ),
    GoRoute(
      path: '/patient/doctor/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'd1';
        return DoctorDetailScreen(doctorId: id);
      },
    ),
    GoRoute(
      path: RouteConstants.bookSlot,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'd1';
        return SlotBookingScreen(doctorId: id);
      },
    ),
    GoRoute(
      path: RouteConstants.bookingSuccess,
      builder: (context, state) => const BookingSuccessScreen(),
    ),
    GoRoute(
      path: RouteConstants.prescriptionList,
      builder: (context, state) => const PrescriptionListScreen(),
    ),
    GoRoute(
      path: RouteConstants.prescriptionDetail,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'rx-901';
        return PrescriptionDetailScreen(prescriptionId: id);
      },
    ),

    // DOCTOR SHELL
    ShellRoute(
      builder: (context, state, child) => DoctorMainShell(child: child),
      routes: [
        GoRoute(
          path: RouteConstants.doctorHome,
          builder: (context, state) => const DoctorDashboardScreen(),
        ),
        GoRoute(
          path: RouteConstants.doctorSchedule,
          builder: (context, state) => const DoctorScheduleScreen(),
        ),
        GoRoute(
          path: RouteConstants.doctorProfile,
          builder: (context, state) => const DoctorProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: RouteConstants.writePrescription,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'apt-001';
        return WritePrescriptionScreen(appointmentId: id);
      },
    ),

    // ADMIN SHELL
    ShellRoute(
      builder: (context, state, child) => AdminMainShell(child: child),
      routes: [
        GoRoute(
          path: RouteConstants.adminHome,
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: RouteConstants.doctorVerificationQueue,
          builder: (context, state) => const DoctorVerificationQueueScreen(),
        ),
        GoRoute(
          path: RouteConstants.adminSpecializations,
          builder: (context, state) => const SpecializationManagementScreen(),
        ),
      ],
    ),
    GoRoute(
      path: RouteConstants.doctorCredentialReview,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'd1';
        return DoctorCredentialReviewScreen(doctorId: id);
      },
    ),
  ],
);
