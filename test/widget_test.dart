import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trackmaker_mobile/app/trackmaker_app.dart';
import 'package:trackmaker_mobile/application/tracking/tracking_providers.dart';
import 'package:trackmaker_mobile/core/error/app_error.dart';
import 'package:trackmaker_mobile/core/result/result.dart';
import 'package:trackmaker_mobile/domain/location/location_fix.dart';
import 'package:trackmaker_mobile/infrastructure/location/location_repository.dart';
import 'package:trackmaker_mobile/infrastructure/location/permission_service.dart';
import 'package:trackmaker_mobile/infrastructure/storage/in_memory_route_repository.dart';
import 'package:trackmaker_mobile/presentation/tracker/tracker_map.dart';

/// Stub that replaces the real [LocationRepository] during tests where the
/// geolocator platform plugin is unavailable.
final class _StubLocationRepository implements LocationRepository {
  const _StubLocationRepository();

  @override
  Future<Result<bool, AppError>> ensureServiceEnabled() async => const Ok(true);

  @override
  Future<Result<LocationFix, AppError>> getCurrentLocation() async => Ok(
    LocationFix(
      latitude: 51.5072,
      longitude: -0.1276,
      timestamp: DateTime.now(),
      source: LocationSource.replay,
    ),
  );

  @override
  Stream<Result<LocationFix, AppError>> watchLocation() async* {
    yield Ok(
      LocationFix(
        latitude: 51.5072,
        longitude: -0.1276,
        timestamp: DateTime.now(),
        source: LocationSource.replay,
      ),
    );
  }
}

/// Stub that replaces the real [PermissionService] during tests.
final class _StubPermissionService implements PermissionService {
  const _StubPermissionService();

  @override
  Future<Result<PermissionState, AppError>> locationPermissionState() async =>
      const Ok(PermissionState.granted);

  @override
  Future<Result<PermissionState, AppError>> requestLocationPermission() async =>
      const Ok(PermissionState.granted);
}

/// Stub that replaces the [TrackerMap] widget during tests where MapLibre
/// is unavailable.
final class _TrackerMapStub extends StatelessWidget {
  const _TrackerMapStub();

  @override
  Widget build(BuildContext context) => const Center(
    child: Text('TrackerMap (stub)'),
  );
}

void main() {
  testWidgets('renders TrackMaker shell', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          trackerMapWidgetProvider.overrideWithValue(
            const _TrackerMapStub(),
          ),
          locationRepositoryProvider.overrideWithValue(
            const _StubLocationRepository(),
          ),
          permissionServiceProvider.overrideWithValue(
            const _StubPermissionService(),
          ),
          routeRepositoryProvider.overrideWithValue(
            InMemoryRouteRepository(),
          ),
        ],
        child: const TrackmakerApp(),
      ),
    );

    // Stub map is rendered when not bootstrapping.
    // The Trackmaker shell title is no longer displayed.
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pump();

    expect(find.text('TrackerMap (stub)'), findsOneWidget);
  });
}
