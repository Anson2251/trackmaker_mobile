import 'dart:math';

/// Haversine formula for great-circle distance on a sphere.
///
/// Returns distance in meters between two WGS84 points.
/// Swapping to Vincenty (via proj4dart) for higher precision is
/// straightforward when needed — proj4dart is already a dependency.
double haversineDistance({
  required double lat1,
  required double lon1,
  required double lat2,
  required double lon2,
}) {
  const double r = 6371000; // Earth mean radius in metres

  final double dLat = _toRadians(lat2 - lat1);
  final double dLon = _toRadians(lon2 - lon1);

  final double a = _sinSq(dLat / 2) +
      cos(_toRadians(lat1)) * cos(_toRadians(lat2)) * _sinSq(dLon / 2);

  return r * 2 * asin(sqrt(a));
}

double _toRadians(double degrees) => degrees * 3.141592653589793 / 180;

double _sinSq(double x) {
  final double s = sin(x);
  return s * s;
}
