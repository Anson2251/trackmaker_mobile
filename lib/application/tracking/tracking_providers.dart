import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../infrastructure/location/location_repository.dart';
import '../../infrastructure/location/permission_service.dart';
import '../../infrastructure/storage/route_repository.dart';
import 'tracking_event_bus.dart';
import 'tracking_service.dart';
import 'tracking_state.dart';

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

final Provider<TrackingService> trackingServiceProvider =
    Provider<TrackingService>((final ref) {
      final TrackingService service = TrackingService(
        locationRepository: ref.read(locationRepositoryProvider),
        permissionService: ref.read(permissionServiceProvider),
        routeRepository: ref.read(routeRepositoryProvider),
        eventBus: ref.read(trackingEventBusProvider),
      );
      ref.onDispose(() {
        service.dispose();
      });
      return service;
    });

final StreamProvider<TrackingState> trackingStateProvider =
    StreamProvider<TrackingState>(
      (final ref) => ref.watch(trackingServiceProvider).stream,
    );
