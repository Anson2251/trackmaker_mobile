import 'package:rxdart/rxdart.dart';

import '../../../application/tracking/tracking_event.dart';
import '../../../core/error/app_error.dart';
import '../../../core/result/result.dart';
import '../../../core/stream/cold_stream.dart';
import '../../../domain/location/location_fix.dart';
import '../../../domain/tracking/track_point.dart';
import '../../../domain/tracking/track_route.dart';
import 'map_command.dart';

final class TrackerMapCommandFactory {
  const TrackerMapCommandFactory();

  Stream<MapCommand> build({
    required ColdStream<TrackingEvent> events,
    required Stream<Result<LocationFix, AppError>> locationFixes,
  }) =>
      Rx.merge(<Stream<MapCommand>>[
        events().asyncExpand(_onEvent),
        _onLocationFixes(locationFixes),
      ]);

  Stream<MapCommand> _onEvent(TrackingEvent event) => switch (event) {
    TrackingStarted(:final route) => _onTrackingStarted(route),
    TrackingStopped() => _onTrackingStopped(),
    TrackingLocationReceived(:final locationFix, :final route) =>
      _onLocationReceived(locationFix, route),
    TrackingFailed() => const Stream<MapCommand>.empty(),
  };

  Stream<MapCommand> _onTrackingStarted(TrackRoute route) async* {
    yield const ClearRouteOverlays();
    if (route.points.isNotEmpty) {
      final TrackPoint last = route.points.last;
      yield DrawCurrentLocationMarker(last);
      yield FollowRoutePoint(last);
    }
    if (route.points.length > 1) {
      yield DrawRoutePolyline(route.points);
    }
  }

  Stream<MapCommand> _onTrackingStopped() async* {
    yield const ClearRouteOverlays();
  }

  Stream<MapCommand> _onLocationReceived(
    LocationFix locationFix,
    TrackRoute route,
  ) async* {
    final TrackPoint point = TrackPoint.fromLocationFix(locationFix);
    yield const ClearRouteOverlays();
    yield DrawCurrentLocationMarker(point);
    if (route.points.length > 1) {
      yield DrawRoutePolyline(route.points);
    }
    yield FollowRoutePoint(point);
  }

  /// Converts the raw hot location stream into marker + focus commands.
  ///
  /// The first fix emits [FocusOnLocation] (initial camera move) +
  /// [DrawCurrentLocationMarker].  Subsequent fixes emit only the marker
  /// update so the route polyline is never accidentally cleared.
  Stream<MapCommand> _onLocationFixes(
    Stream<Result<LocationFix, AppError>> fixes,
  ) {
    bool isFirst = true;

    return fixes.asyncExpand((final Result<LocationFix, AppError> result) async* {
      final LocationFix? fix = result.match(
        ok: (final f) => f,
        err: (_) => null,
      );
      if (fix == null) return;

      if (isFirst) {
        isFirst = false;
        yield FocusOnLocation(fix);
      }

      yield DrawCurrentLocationMarker(TrackPoint.fromLocationFix(fix));
    });
  }
}
