import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_controller.dart';
import '../../infrastructure/location/geolocator_location_repository.dart';
import '../../infrastructure/location/geolocator_permission_service.dart';
import '../../infrastructure/storage/in_memory_route_repository.dart';
import '../trackmaker_app.dart';

Future<void> bootstrapAndRun() async {
  runApp(
    ProviderScope(
      overrides: <Override>[
        locationRepositoryProvider.overrideWithValue(
          const GeolocatorLocationRepository(),
        ),
        permissionServiceProvider.overrideWithValue(
          const GeolocatorPermissionService(),
        ),
        routeRepositoryProvider.overrideWithValue(InMemoryRouteRepository()),
      ],
      child: const TrackmakerApp(),
    ),
  );
}
