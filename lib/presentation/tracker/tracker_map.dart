import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../application/tracking/tracking_controller.dart';
import '../../application/tracking/tracking_state.dart';
import '../../core/config/map_config.dart';
import '../../domain/tracking/track_point.dart';
import '../../domain/tracking/track_route.dart';

final Provider<Widget> trackerMapWidgetProvider = Provider<Widget>(
  (final ref) => const TrackerMap(),
);

final class TrackerMap extends ConsumerStatefulWidget {
  const TrackerMap({super.key});

  @override
  ConsumerState<TrackerMap> createState() => _TrackerMapState();
}

final class _TrackerMapState extends ConsumerState<TrackerMap> {
  MapLibreMapController? _controller;

  static const LatLng kDefaultCenter = LatLng(51.5072, -0.1276);

  @override
  Widget build(BuildContext context) => MapLibreMap(
    styleString: maptilerOutdoorStyleUrl,
    initialCameraPosition: const CameraPosition(
      target: kDefaultCenter,
      zoom: 14.0,
    ),
    onMapCreated: _onMapCreated,
  );

  @override
  void didUpdateWidget(covariant TrackerMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateAnnotations();
  }

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
    // Listen for state changes after the map is ready.
    ref.listenManual(trackingControllerProvider, _onStateChanged);
  }

  void _onStateChanged(TrackingState? prev, TrackingState next) {
    _updateAnnotations();
  }

  Future<void> _updateAnnotations() async {
    final MapLibreMapController? c = _controller;
    if (c == null) return;

    final TrackingState state = ref.read(trackingControllerProvider);
    final TrackRoute? activeRoute = state.activeRoute;

    try {
      await c.clearLines();
      await c.clearCircles();

      // Current location marker
      if (activeRoute != null && activeRoute.points.isNotEmpty) {
        final TrackPoint last = activeRoute.points.last;
        await c.addCircle(
          CircleOptions(
            geometry: LatLng(last.latitude, last.longitude),
            circleColor: '#1A73E8',
            circleRadius: 8.0,
            circleStrokeWidth: 3.0,
            circleStrokeColor: '#FFFFFF',
            circleStrokeOpacity: 1.0,
          ),
        );
      }

      // Route polyline
      if (activeRoute != null && activeRoute.points.length > 1) {
        final List<LatLng> geometry = activeRoute.points
            .map((final TrackPoint p) => LatLng(p.latitude, p.longitude))
            .toList();
        await c.addLine(
          LineOptions(geometry: geometry, lineColor: '#28A745', lineWidth: 4.0),
        );
      }
    } catch (_) {
      // Annotations update is best-effort during MVP.
    }
  }
}
