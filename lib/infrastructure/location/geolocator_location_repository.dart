import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:rxdart/rxdart.dart';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/location/location_fix.dart';
import 'location_repository.dart';

final class GeolocatorLocationRepository implements LocationRepository {
  const GeolocatorLocationRepository();

  static final _subject = BehaviorSubject<Result<LocationFix, AppError>>();

  // ignore: unused_field — keeps the shared upstream subscription alive
  static StreamSubscription<Position>? _upstreamSubscription;
  static bool _started = false;

  @override
  Future<Result<bool, AppError>> ensureServiceEnabled() async {
    try {
      final bool isEnabled = await Geolocator.isLocationServiceEnabled();
      return Ok<bool, AppError>(isEnabled);
    } on Object catch (e, s) {
      return Err<bool, AppError>(
        AppError(
          kind: ErrorKind.unavailable,
          message: 'Failed to check location service status.',
          cause: e,
          stackTrace: s,
        ),
      );
    }
  }

  @override
  Future<Result<LocationFix, AppError>> getCurrentLocation() async {
    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      );
      return Ok<LocationFix, AppError>(_toFix(position));
    } on Object catch (e, s) {
      return Err<LocationFix, AppError>(
        AppError(
          kind: ErrorKind.unexpected,
          message: 'Failed to obtain current location.',
          cause: e,
          stackTrace: s,
        ),
      );
    }
  }

  @override
  Stream<Result<LocationFix, AppError>> watchLocation() {
    _ensureStarted();
    return _subject.stream;
  }

  static void _ensureStarted() {
    if (_started) {
      return;
    }
    _started = true;

    _upstreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(
      (final Position position) {
        _subject.add(Ok<LocationFix, AppError>(_toFix(position)));
      },
      onError: (final Object e, final StackTrace s) {
        _subject.add(
          Err<LocationFix, AppError>(
            AppError(
              kind: ErrorKind.unexpected,
              message: 'Location stream failed.',
              cause: e,
              stackTrace: s,
            ),
          ),
        );
      },
      cancelOnError: false,
    );
  }

  static LocationFix _toFix(Position position) => LocationFix(
    latitude: position.latitude,
    longitude: position.longitude,
    timestamp: position.timestamp,
    source: LocationSource.gps,
    accuracy: position.accuracy,
    verticalAccuracy: position.altitudeAccuracy,
    altitude: position.altitude,
    heading: position.heading,
    headingAccuracy: position.headingAccuracy,
    speed: position.speed,
    speedAccuracy: position.speedAccuracy,
  );
}
