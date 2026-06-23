import '../../core/error/app_error.dart';
import '../../core/result/result.dart';

abstract interface class PermissionService {
  Future<Result<PermissionState, AppError>> locationPermissionState();

  Future<Result<PermissionState, AppError>> requestLocationPermission();
}

enum PermissionState { unknown, denied, permanentlyDenied, granted }
