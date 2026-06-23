import 'package:flutter/foundation.dart';

import 'track_point.dart';

@immutable
final class TrackRoute {
  const TrackRoute({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.points,
    this.recordedDuration = Duration.zero,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TrackPoint> points;
  final Duration recordedDuration;

  TrackRoute copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<TrackPoint>? points,
    Duration? recordedDuration,
  }) => TrackRoute(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    points: points ?? this.points,
    recordedDuration: recordedDuration ?? this.recordedDuration,
  );
}
