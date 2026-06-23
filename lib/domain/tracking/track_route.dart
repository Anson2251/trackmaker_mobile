import 'package:flutter/foundation.dart';

import '../../core/geo/distance.dart' as geo;
import 'route_style.dart';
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
    this.notes,
    this.style = RouteStyle.defaultGreen,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TrackPoint> points;
  final Duration recordedDuration;

  /// Route-level notes (plain text for MVP).
  final String? notes;

  /// Visual style (colour, stroke width).
  final RouteStyle style;

  /// Total length in metres computed from consecutive point distances.
  double get distanceInMeters {
    if (points.length < 2) return 0;
    double total = 0;
    for (int i = 1; i < points.length; i++) {
      total += geo.haversineDistance(
        lat1: points[i - 1].latitude,
        lon1: points[i - 1].longitude,
        lat2: points[i].latitude,
        lon2: points[i].longitude,
      );
    }
    return total;
  }

  String get formattedDistance {
    final double m = distanceInMeters;
    if (m < 1000) return '${m.toStringAsFixed(0)} m';
    return '${(m / 1000).toStringAsFixed(1)} km';
  }

  TrackRoute copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<TrackPoint>? points,
    Duration? recordedDuration,
    String? notes,
    bool clearNotes = false,
    RouteStyle? style,
  }) => TrackRoute(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    points: points ?? this.points,
    recordedDuration: recordedDuration ?? this.recordedDuration,
    notes: clearNotes ? null : notes ?? this.notes,
    style: style ?? this.style,
  );
}
