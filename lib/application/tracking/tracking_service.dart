import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/location/location_fix.dart';
import '../../domain/space/space.dart';
import '../../domain/tracking/route_style.dart';
import '../../domain/tracking/track_point.dart';
import '../../domain/tracking/track_route.dart';
import '../../infrastructure/location/location_repository.dart';
import '../../infrastructure/location/permission_service.dart';
import '../../infrastructure/storage/route_repository.dart';
import 'tracking_event.dart';
import 'tracking_event_bus.dart';
import 'tracking_state.dart';

final class TrackingService {
  TrackingService({
    required this._locationRepository,
    required this._permissionService,
    required this._routeRepository,
    required this._eventBus,
  });

  final LocationRepository _locationRepository;
  final PermissionService _permissionService;
  final RouteRepository _routeRepository;
  final TrackingEventBus _eventBus;

  final BehaviorSubject<TrackingState> _state =
      BehaviorSubject<TrackingState>.seeded(TrackingState.initial());

  /// The current snapshot.
  TrackingState get current => _state.value;

  /// Hot stream that emits every state transition.
  Stream<TrackingState> get stream => _state.stream;

  StreamSubscription<Result<LocationFix, AppError>>? _trackingSubscription;

  // ── Bootstrap ──────────────────────────────────────────────────────

  Future<void> bootstrap() async {
    final Result<List<TrackRoute>, AppError> routesResult =
        await _routeRepository.listRoutes();
    routesResult.match(
      ok: (final List<TrackRoute> routes) {
        final Space defaultSpace = Space(
          id: 'default',
          name: 'My Space',
          routes: routes,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        _state.add(
          current.copyWith(
            isBootstrapping: false,
            spaces: <Space>[defaultSpace],
            currentSpaceId: 'default',
            clearLastErrorMessage: true,
          ),
        );
      },
      err: (final AppError error) {
        _state.add(
          current.copyWith(
            isBootstrapping: false,
            lastErrorMessage: error.message,
          ),
        );
      },
    );
  }

  // ── Recording ──────────────────────────────────────────────────────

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
      _state.add(current.copyWith(lastErrorMessage: error.message));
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
      _state.add(current.copyWith(lastErrorMessage: error.message));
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

    _state.add(
      current.copyWith(
        isRecording: true,
        activeRoute: route,
        clearLastErrorMessage: true,
      ),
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

    final TrackRoute? route = current.activeRoute;
    if (route == null) {
      _state.add(current.copyWith(isRecording: false, isPaused: false, clearActiveRoute: true));
      return;
    }

    final Result<void, AppError> saveResult = await _routeRepository.saveRoute(
      route,
    );
    saveResult.match(
      ok: (_) {
        final Space? space = current.currentSpace;
        if (space == null) {
          _state.add(
            current.copyWith(isRecording: false, clearActiveRoute: true),
          );
          return;
        }

        final Space updatedSpace = space.copyWith(
          routes: List<TrackRoute>.of(space.routes)..insert(0, route),
          updatedAt: DateTime.now(),
        );
        final List<Space> updatedSpaces = current.spaces.map(
          (final Space s) => s.id == updatedSpace.id ? updatedSpace : s,
        ).toList();

        _state.add(
          current.copyWith(
            isRecording: false,
            isPaused: false,
            spaces: updatedSpaces,
            clearActiveRoute: true,
          ),
        );
        _eventBus.publish(TrackingStopped(route));
      },
      err: (final AppError error) {
        _state.add(
          current.copyWith(
            isRecording: false,
            isPaused: false,
            lastErrorMessage: error.message,
          ),
        );
        _eventBus.publish(TrackingFailed(error));
      },
    );
  }

  void dismissError() {
    _state.add(current.copyWith(clearLastErrorMessage: true));
  }

  void pauseTracking() {
    _trackingSubscription?.cancel();
    _trackingSubscription = null;
    _state.add(current.copyWith(isPaused: true));
  }

  void resumeTracking() {
    _trackingSubscription = _locationRepository.watchLocation().listen(
      _onLocationEvent,
    );
    _state.add(current.copyWith(isPaused: false));
  }

  // ── Space / route mutation helpers ─────────────────────────────────

  void updateSpaceNotes(String notes) {
    final Space? space = current.currentSpace;
    if (space == null) return;
    final Space updated = space.copyWith(
      notes: notes,
      updatedAt: DateTime.now(),
    );
    _state.add(
      current.copyWith(
        spaces: current.spaces.map(
          (final Space s) => s.id == updated.id ? updated : s,
        ).toList(),
      ),
    );
  }

  void updateRouteNotes(String routeId, String? notes) {
    final Space? space = current.currentSpace;
    if (space == null) return;
    final List<TrackRoute> updatedRoutes = space.routes.map(
      (final TrackRoute r) {
        if (r.id != routeId) return r;
        return r.copyWith(notes: notes, clearNotes: notes == null);
      },
    ).toList();
    final Space updated = space.copyWith(
      routes: updatedRoutes,
      updatedAt: DateTime.now(),
    );
    _state.add(
      current.copyWith(
        spaces: current.spaces.map(
          (final Space s) => s.id == updated.id ? updated : s,
        ).toList(),
      ),
    );
  }

  void updateRouteStyle(String routeId, RouteStyle style) {
    final Space? space = current.currentSpace;
    if (space == null) return;
    final List<TrackRoute> updatedRoutes = space.routes.map(
      (final TrackRoute r) {
        if (r.id != routeId) return r;
        return r.copyWith(style: style);
      },
    ).toList();
    final Space updated = space.copyWith(
      routes: updatedRoutes,
      updatedAt: DateTime.now(),
    );
    _state.add(
      current.copyWith(
        spaces: current.spaces.map(
          (final Space s) => s.id == updated.id ? updated : s,
        ).toList(),
      ),
    );
  }

  // ── Lifecycle ──────────────────────────────────────────────────────

  void dispose() {
    unawaited(_trackingSubscription?.cancel());
    unawaited(_state.close());
  }

  // ── Internals ──────────────────────────────────────────────────────

  void _onLocationEvent(Result<LocationFix, AppError> event) {
    event.match(
      ok: (final LocationFix locationFix) {
        final TrackRoute? route = current.activeRoute;
        if (route == null) {
          return;
        }
        final TrackPoint point = TrackPoint.fromLocationFix(locationFix);
        final TrackRoute updatedRoute = route.copyWith(
          updatedAt: point.recordedAt,
          points: List<TrackPoint>.of(route.points)..add(point),
        );
        _state.add(current.copyWith(activeRoute: updatedRoute));
        _eventBus.publish(TrackingLocationReceived(
          locationFix: locationFix,
          route: updatedRoute,
        ));
      },
      err: (final AppError error) {
        _state.add(current.copyWith(lastErrorMessage: error.message));
        _eventBus.publish(TrackingFailed(error));
      },
    );
  }
}
