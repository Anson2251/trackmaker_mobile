import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../application/tracking/tracking_providers.dart';
import '../../core/config/map_config.dart';
import '../../core/stream/cold_stream.dart';
import '../../domain/tracking/track_point.dart';
import 'map/map_command.dart';
import 'map/tracker_map_command_factory.dart';

final Provider<Widget> trackerMapWidgetProvider = Provider<Widget>(
  (final ref) => TrackerMap(commandStream: ref.watch(trackerMapCommandStreamProvider)),
);

final Provider<ColdStream<MapCommand>> trackerMapCommandStreamProvider =
    Provider<ColdStream<MapCommand>>((final ref) {
      const TrackerMapCommandFactory factory = TrackerMapCommandFactory();

      Stream<MapCommand> commands() => factory.build(
        events: ref.read(trackingEventBusProvider).stream(),
        locationFixes: ref.read(locationRepositoryProvider).watchLocation(),
      );

      return commands;
    });

final class TrackerMap extends ConsumerStatefulWidget {
  const TrackerMap({required this.commandStream, super.key});

  final ColdStream<MapCommand> commandStream;

  @override
  ConsumerState<TrackerMap> createState() => _TrackerMapState();
}

final class _TrackerMapState extends ConsumerState<TrackerMap> {
  static const LatLng kDefaultCenter = LatLng(51.5072, -0.1276);

  MapLibreMapController? _controller;
  StreamSubscription<MapCommand>? _commandSubscription;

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
    if (oldWidget.commandStream != widget.commandStream) {
      unawaited(_bindCommandStream());
    }
  }


  @override
  void dispose() {
    unawaited(_commandSubscription?.cancel());
    super.dispose();
  }

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
    unawaited(_bindCommandStream());
  }

  Future<void> _bindCommandStream() async {
    await _commandSubscription?.cancel();
    _commandSubscription = widget.commandStream().listen(_runCommand);
  }

  Future<void> _runCommand(MapCommand command) async {
    final MapLibreMapController? controller = _controller;
    if (controller == null) {
      return;
    }

    try {
      switch (command) {
        case ClearRouteOverlays():
          await controller.clearLines();
          await controller.clearCircles();
        case DrawCurrentLocationMarker(:final point):
          await controller.clearCircles();
          await controller.addCircle(
            CircleOptions(
              geometry: LatLng(point.latitude, point.longitude),
              circleColor: '#1A73E8',
              circleRadius: 8.0,
              circleStrokeWidth: 3.0,
              circleStrokeColor: '#FFFFFF',
              circleStrokeOpacity: 1.0,
            ),
          );
        case DrawRoutePolyline(:final points):
          await controller.addLine(
            LineOptions(
              geometry: points
                  .map((final TrackPoint p) => LatLng(p.latitude, p.longitude))
                  .toList(),
              lineColor: '#28A745',
              lineWidth: 4.0,
            ),
          );
        case FocusOnLocation(:final locationFix):
          await controller.moveCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(locationFix.latitude, locationFix.longitude),
              14.0,
            ),
          );
        case FollowRoutePoint(:final point):
          await controller.animateCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(point.latitude, point.longitude),
              14.0,
            ),
          );
        case IgnoreMapCommand():
          return;
      }
    } catch (_) {
      // Map rendering is best-effort during MVP.
    }
  }
}
