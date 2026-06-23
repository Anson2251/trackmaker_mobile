import '../location/location_fix.dart';

final class TrackPoint {
  const TrackPoint({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.accuracy,
    this.altitude,
    this.heading,
    this.speed,
  });

  factory TrackPoint.fromLocationFix(LocationFix fix) => TrackPoint(
    latitude: fix.latitude,
    longitude: fix.longitude,
    recordedAt: fix.timestamp,
    accuracy: fix.accuracy,
    altitude: fix.altitude,
    heading: fix.heading,
    speed: fix.speed,
  );

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final double? accuracy;
  final double? altitude;
  final double? heading;
  final double? speed;
}
