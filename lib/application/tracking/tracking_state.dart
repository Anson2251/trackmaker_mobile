import '../../domain/tracking/track_route.dart';

final class TrackingState {
  const TrackingState({
    required this.isBootstrapping,
    required this.isRecording,
    required this.routes,
    this.activeRoute,
    this.lastErrorMessage,
  });

  factory TrackingState.initial() => const TrackingState(
    isBootstrapping: true,
    isRecording: false,
    routes: <TrackRoute>[],
  );

  final bool isBootstrapping;
  final bool isRecording;
  final List<TrackRoute> routes;
  final TrackRoute? activeRoute;
  final String? lastErrorMessage;

  TrackingState copyWith({
    bool? isBootstrapping,
    bool? isRecording,
    List<TrackRoute>? routes,
    TrackRoute? activeRoute,
    String? lastErrorMessage,
    bool clearActiveRoute = false,
    bool clearLastErrorMessage = false,
  }) => TrackingState(
    isBootstrapping: isBootstrapping ?? this.isBootstrapping,
    isRecording: isRecording ?? this.isRecording,
    routes: routes ?? this.routes,
    activeRoute: clearActiveRoute ? null : activeRoute ?? this.activeRoute,
    lastErrorMessage: clearLastErrorMessage
        ? null
        : lastErrorMessage ?? this.lastErrorMessage,
  );
}
