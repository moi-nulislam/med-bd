// lib/core/errors/failure.dart
// Failure is the UI-facing representation of an AppException.
// Controllers catch AppException, map it to Failure, and
// expose it to widgets via AsyncValue.error.

sealed class Failure {
  final String message;
  const Failure(this.message);
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

final class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}

final class SlotConflictFailure extends Failure {
  const SlotConflictFailure()
      : super('This slot was just taken. Please pick another.');
}

final class NetworkFailure extends Failure {
  const NetworkFailure() : super('No internet connection.');
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

final class UnknownFailure extends Failure {
  const UnknownFailure() : super('An unexpected error occurred.');
}
