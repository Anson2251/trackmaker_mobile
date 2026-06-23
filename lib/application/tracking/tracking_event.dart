import '../../core/error/app_error.dart';
import '../../domain/location/location_fix.dart';
import '../../domain/tracking/track_route.dart';

sealed class TrackingEvent {
  const TrackingEvent();
}

final class TrackingStarted extends TrackingEvent {
  const TrackingStarted(this.route);

  final TrackRoute route;
}

final class TrackingStopped extends TrackingEvent {
  const TrackingStopped(this.route);

  final TrackRoute route;
}

final class TrackingLocationReceived extends TrackingEvent {
  const TrackingLocationReceived(this.locationFix);

  final LocationFix locationFix;
}

final class TrackingFailed extends TrackingEvent {
  const TrackingFailed(this.error);

  final AppError error;
}
