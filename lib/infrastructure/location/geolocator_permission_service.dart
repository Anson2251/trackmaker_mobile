import 'package:geolocator/geolocator.dart';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import 'permission_service.dart';

final class GeolocatorPermissionService implements PermissionService {
  const GeolocatorPermissionService();

  @override
  Future<Result<PermissionState, AppError>> locationPermissionState() async {
    try {
      final LocationPermission permission = await Geolocator.checkPermission();
      return Ok<PermissionState, AppError>(_toState(permission));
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
      final LocationPermission currentPermission =
          await Geolocator.checkPermission();
      final PermissionState currentState = _toState(currentPermission);
      if (currentState == PermissionState.granted ||
          currentState == PermissionState.permanentlyDenied) {
        return Ok<PermissionState, AppError>(currentState);
      }

      final LocationPermission requestedPermission =
          await Geolocator.requestPermission();
      return Ok<PermissionState, AppError>(_toState(requestedPermission));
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

  static PermissionState _toState(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse => PermissionState.granted,
        LocationPermission.denied => PermissionState.denied,
        LocationPermission.deniedForever => PermissionState.permanentlyDenied,
        LocationPermission.unableToDetermine => PermissionState.unknown,
      };
}
