import 'package:permission_handler/permission_handler.dart';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import 'permission_service.dart';

final class PermissionHandlerPermissionService implements PermissionService {
  const PermissionHandlerPermissionService();

  static Permission get _foregroundLocationPermission =>
      Permission.locationWhenInUse;

  @override
  Future<Result<PermissionState, AppError>> locationPermissionState() async {
    try {
      final PermissionStatus status =
          await _foregroundLocationPermission.status;
      return Ok<PermissionState, AppError>(_toState(status));
    } on Object catch (e, s) {
      return Err<PermissionState, AppError>(
        AppError(
          kind: ErrorKind.unexpected,
          message: 'Failed to check location permission status.',
          cause: e,
          stackTrace: s,
        ),
      );
    }
  }

  @override
  Future<Result<PermissionState, AppError>> requestLocationPermission() async {
    try {
      final PermissionStatus currentStatus =
          await _foregroundLocationPermission.status;
      if (currentStatus.isGranted || currentStatus.isLimited) {
        return Ok<PermissionState, AppError>(_toState(currentStatus));
      }

      final PermissionStatus requestedStatus =
          await _foregroundLocationPermission.request();
      return Ok<PermissionState, AppError>(_toState(requestedStatus));
    } on Object catch (e, s) {
      return Err<PermissionState, AppError>(
        AppError(
          kind: ErrorKind.unexpected,
          message: 'Failed to request location permission.',
          cause: e,
          stackTrace: s,
        ),
      );
    }
  }

  static PermissionState _toState(PermissionStatus status) => switch (status) {
    PermissionStatus.granted ||
    PermissionStatus.limited => PermissionState.granted,
    PermissionStatus.denied => PermissionState.denied,
    PermissionStatus.permanentlyDenied ||
    PermissionStatus.restricted => PermissionState.permanentlyDenied,
    PermissionStatus.provisional => PermissionState.unknown,
  };
}
