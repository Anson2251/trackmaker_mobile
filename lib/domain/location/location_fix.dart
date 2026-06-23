enum LocationSource {
  gps,
  fused,
  replay,
}

final class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.source,
    this.accuracy,
    this.verticalAccuracy,
    this.altitude,
    this.heading,
    this.headingAccuracy,
    this.speed,
    this.speedAccuracy,
  });

  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final LocationSource source;
  final double? accuracy;
  final double? verticalAccuracy;
  final double? altitude;
  final double? heading;
  final double? headingAccuracy;
  final double? speed;
  final double? speedAccuracy;
}
