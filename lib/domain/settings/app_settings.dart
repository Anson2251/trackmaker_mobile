final class AppSettings {
  const AppSettings({required this.keepScreenOnDuringTracking});

  final bool keepScreenOnDuringTracking;

  static const AppSettings defaults = AppSettings(
    keepScreenOnDuringTracking: true,
  );

  AppSettings copyWith({bool? keepScreenOnDuringTracking}) => AppSettings(
    keepScreenOnDuringTracking:
        keepScreenOnDuringTracking ?? this.keepScreenOnDuringTracking,
  );
}
