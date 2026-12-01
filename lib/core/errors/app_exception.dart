// lib/core/errors/app_exception.dart

/// Base exception for all MedBD application-level errors.
/// Never throw raw Supabase or PostgrestException to the UI layer —
/// always map them through this hierarchy first.
sealed class AppException implements Exception {
  final String message;
  final String? code;

  const AppException({required this.message, this.code});

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

/// Authentication failures (login, signup, session)
final class AuthException extends AppException {
  const AuthException({required super.message, super.code});
}

/// Data not found
final class NotFoundException extends AppException {
  const NotFoundException({required super.message, super.code});
}

/// User attempted an unauthorized action
final class PermissionException extends AppException {
  const PermissionException({required super.message, super.code});
}

/// Appointment slot conflict (double-booking detected)
final class SlotConflictException extends AppException {
  const SlotConflictException()
      : super(
          message: 'This slot was just booked. Please choose another.',
          code: 'SLOT_CONFLICT',
        );
}

/// Network or connectivity error
final class NetworkException extends AppException {
  const NetworkException({super.message = 'No internet connection.', super.code});
}

/// Server-side unexpected error
final class ServerException extends AppException {
  const ServerException({required super.message, super.code});
}

/// File size or type validation failure
final class FileValidationException extends AppException {
  const FileValidationException({required super.message, super.code});
}

/// Generic unknown error
final class UnknownException extends AppException {
  const UnknownException({super.message = 'An unexpected error occurred.', super.code});
}
