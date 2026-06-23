import '../../../domain/location/location_fix.dart';
import '../../../domain/tracking/track_point.dart';

sealed class MapCommand {
  const MapCommand();
}

final class ClearRouteOverlays extends MapCommand {
  const ClearRouteOverlays();
}

final class DrawCurrentLocationMarker extends MapCommand {
  const DrawCurrentLocationMarker(this.point);

  final TrackPoint point;
}

final class DrawRoutePolyline extends MapCommand {
  const DrawRoutePolyline(this.points);

  final List<TrackPoint> points;
}

final class FocusOnLocation extends MapCommand {
  const FocusOnLocation(this.locationFix);

  final LocationFix locationFix;
}

final class FollowRoutePoint extends MapCommand {
  const FollowRoutePoint(this.point);

  final TrackPoint point;
}

final class IgnoreMapCommand extends MapCommand {
  const IgnoreMapCommand();
}
