final class ActiveTrackingSession {
  const ActiveTrackingSession({
    required this.routeId,
    required this.startedAt,
    required this.previouslyRecordedDuration,
  });

  final String routeId;
  final DateTime startedAt;
  final Duration previouslyRecordedDuration;

  Duration currentRecordedDuration(DateTime now) =>
      previouslyRecordedDuration + now.difference(startedAt);
}
