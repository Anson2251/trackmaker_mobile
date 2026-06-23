import 'dart:async';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/location/location_fix.dart';

abstract interface class LocationRepository {
  Future<Result<bool, AppError>> ensureServiceEnabled();

  Future<Result<LocationFix, AppError>> getCurrentLocation();

  Stream<Result<LocationFix, AppError>> watchLocation();
}
