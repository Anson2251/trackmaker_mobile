import '../../domain/space/space.dart';
import '../../domain/tracking/track_route.dart';

final class TrackingState {
  const TrackingState({
    required this.isBootstrapping,
    required this.isRecording,
    required this.isPaused,
    required this.spaces,
    required this.currentSpaceId,
    this.activeRoute,
    this.lastErrorMessage,
  });

  factory TrackingState.initial() => const TrackingState(
    isBootstrapping: true,
    isRecording: false,
    isPaused: false,
    spaces: <Space>[],
    currentSpaceId: '',
  );

  final bool isBootstrapping;
  final bool isRecording;
  final bool isPaused;
  final List<Space> spaces;
  final String currentSpaceId;
  final TrackRoute? activeRoute;
  final String? lastErrorMessage;

  /// Derives the currently active space from [spaces] + [currentSpaceId].
  /// Falls back to the first space when the id is empty but spaces exist.
  Space? get currentSpace {
    if (spaces.isEmpty) return null;
    if (currentSpaceId.isEmpty) return spaces.first;
    return spaces.firstWhere(
      (final Space s) => s.id == currentSpaceId,
      orElse: () => spaces.first,
    );
  }

  /// Shorthand for currentSpace?.routes ?? [].
  List<TrackRoute> get routes => currentSpace?.routes ?? <TrackRoute>[];

  TrackingState copyWith({
    bool? isBootstrapping,
    bool? isRecording,
    bool? isPaused,
    List<Space>? spaces,
    String? currentSpaceId,
    TrackRoute? activeRoute,
    String? lastErrorMessage,
    bool clearActiveRoute = false,
    bool clearLastErrorMessage = false,
  }) => TrackingState(
    isBootstrapping: isBootstrapping ?? this.isBootstrapping,
    isRecording: isRecording ?? this.isRecording,
    isPaused: isPaused ?? this.isPaused,
    spaces: spaces ?? this.spaces,
    currentSpaceId: currentSpaceId ?? this.currentSpaceId,
    activeRoute: clearActiveRoute ? null : activeRoute ?? this.activeRoute,
    lastErrorMessage: clearLastErrorMessage
        ? null
        : lastErrorMessage ?? this.lastErrorMessage,
  );
}
