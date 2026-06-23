import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/location/location_fix.dart';
import '../../domain/tracking/track_point.dart';
import '../../domain/tracking/track_route.dart';
import '../../infrastructure/location/location_repository.dart';
import '../../infrastructure/location/permission_service.dart';
import '../../infrastructure/storage/route_repository.dart';
import 'tracking_event.dart';
import 'tracking_event_bus.dart';
import 'tracking_state.dart';

final class TrackingController extends Notifier<TrackingState> {
  TrackingController();

  StreamSubscription<Result<LocationFix, AppError>>? _trackingSubscription;

  LocationRepository get _locationRepository =>
      ref.read(locationRepositoryProvider);
  PermissionService get _permissionService =>
      ref.read(permissionServiceProvider);
  RouteRepository get _routeRepository => ref.read(routeRepositoryProvider);
  TrackingEventBus get _eventBus => ref.read(trackingEventBusProvider);

  @override
  TrackingState build() {
    ref.onDispose(() {
      unawaited(_trackingSubscription?.cancel());
    });
    return TrackingState.initial();
  }

  Future<void> bootstrap() async {
    final Result<List<TrackRoute>, AppError> routesResult =
        await _routeRepository.listRoutes();
    state = routesResult.match(
      ok: (final routes) => state.copyWith(
        isBootstrapping: false,
        routes: routes,
        clearLastErrorMessage: true,
      ),
      err: (final error) => state.copyWith(
        isBootstrapping: false,
        lastErrorMessage: error.message,
      ),
    );
  }

  Future<void> startTracking() async {
    final Result<bool, AppError> serviceEnabledResult =
        await _locationRepository.ensureServiceEnabled();
    final bool isServiceEnabled = serviceEnabledResult.match(
      ok: (final enabled) => enabled,
      err: (_) => false,
    );

    if (!isServiceEnabled) {
      const AppError error = AppError(
        kind: ErrorKind.unavailable,
        message: 'Location services are disabled.',
      );
      state = state.copyWith(lastErrorMessage: error.message);
      _eventBus.publish(const TrackingFailed(error));
      return;
    }

    final Result<PermissionState, AppError> permissionResult =
        await _permissionService.requestLocationPermission();
    final PermissionState? permissionState = permissionResult.match(
      ok: (final grantedState) => grantedState,
      err: (_) => null,
    );

    if (permissionState != PermissionState.granted) {
      final AppError error = switch (permissionState) {
        PermissionState.permanentlyDenied => const AppError(
          kind: ErrorKind.permanentlyDenied,
          message:
              'Location permission is permanently denied. Please enable it in Settings.',
        ),
        _ => const AppError(
          kind: ErrorKind.permissionDenied,
          message: 'Location permission is required to start tracking.',
        ),
      };
      state = state.copyWith(lastErrorMessage: error.message);
      _eventBus.publish(TrackingFailed(error));
      return;
    }

    final DateTime now = DateTime.now();
    final TrackRoute route = TrackRoute(
      id: now.microsecondsSinceEpoch.toString(),
      name: 'New Route',
      createdAt: now,
      updatedAt: now,
      points: const <TrackPoint>[],
    );

    state = state.copyWith(
      isRecording: true,
      activeRoute: route,
      clearLastErrorMessage: true,
    );
    _eventBus.publish(TrackingStarted(route));

    await _trackingSubscription?.cancel();
    _trackingSubscription = _locationRepository.watchLocation().listen(
      _onLocationEvent,
    );
  }

  Future<void> stopTracking() async {
    await _trackingSubscription?.cancel();
    _trackingSubscription = null;

    final TrackRoute? route = state.activeRoute;
    if (route == null) {
      state = state.copyWith(isRecording: false, clearActiveRoute: true);
      return;
    }

    final Result<void, AppError> saveResult = await _routeRepository.saveRoute(
      route,
    );
    saveResult.match(
      ok: (_) {
        final List<TrackRoute> updatedRoutes = List<TrackRoute>.of(state.routes)
          ..insert(0, route);
        state = state.copyWith(
          isRecording: false,
          routes: updatedRoutes,
          clearActiveRoute: true,
        );
        _eventBus.publish(TrackingStopped(route));
      },
      err: (final error) {
        state = state.copyWith(
          isRecording: false,
          lastErrorMessage: error.message,
        );
        _eventBus.publish(TrackingFailed(error));
      },
    );
  }

  void dismissError() {
    state = state.copyWith(clearLastErrorMessage: true);
  }

  void _onLocationEvent(Result<LocationFix, AppError> event) {
    event.match(
      ok: (final locationFix) {
        final TrackRoute? route = state.activeRoute;
        if (route == null) {
          return;
        }
        final TrackPoint point = TrackPoint.fromLocationFix(locationFix);
        final TrackRoute updatedRoute = route.copyWith(
          updatedAt: point.recordedAt,
          points: List<TrackPoint>.of(route.points)..add(point),
        );
        state = state.copyWith(activeRoute: updatedRoute);
        _eventBus.publish(TrackingLocationReceived(locationFix));
      },
      err: (final error) {
        state = state.copyWith(lastErrorMessage: error.message);
        _eventBus.publish(TrackingFailed(error));
      },
    );
  }
}

final NotifierProvider<TrackingController, TrackingState>
trackingControllerProvider =
    NotifierProvider<TrackingController, TrackingState>(TrackingController.new);

final Provider<TrackingEventBus> trackingEventBusProvider =
    Provider<TrackingEventBus>((final ref) {
      final TrackingEventBus eventBus = TrackingEventBus();
      ref.onDispose(() {
        unawaited(eventBus.dispose());
      });
      return eventBus;
    });

final Provider<LocationRepository> locationRepositoryProvider =
    Provider<LocationRepository>((final ref) {
      throw UnimplementedError(
        'locationRepositoryProvider must be overridden.',
      );
    });

final Provider<PermissionService> permissionServiceProvider =
    Provider<PermissionService>((final ref) {
      throw UnimplementedError('permissionServiceProvider must be overridden.');
    });

final Provider<RouteRepository> routeRepositoryProvider =
    Provider<RouteRepository>((final ref) {
      throw UnimplementedError('routeRepositoryProvider must be overridden.');
    });
