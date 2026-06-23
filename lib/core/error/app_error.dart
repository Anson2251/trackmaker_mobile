enum ErrorKind {
  unexpected,
  validation,
  permissionDenied,
  permanentlyDenied,
  unavailable,
  persistence,
}

final class AppError {
  const AppError({
    required this.kind,
    required this.message,
    this.cause,
    this.stackTrace,
  });

  final ErrorKind kind;
  final String message;
  final Object? cause;
  final StackTrace? stackTrace;
}
