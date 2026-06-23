final class RouteStyle {
  const RouteStyle({
    required this.color,
    this.strokeWidth = 4.0,
  });

  /// Hex colour string, e.g. `#28A745`.
  final String color;

  /// Stroke width in pixels.
  final double strokeWidth;

  static const RouteStyle defaultGreen = RouteStyle(color: '#28A745');

  RouteStyle copyWith({String? color, double? strokeWidth}) => RouteStyle(
    color: color ?? this.color,
    strokeWidth: strokeWidth ?? this.strokeWidth,
  );
}
