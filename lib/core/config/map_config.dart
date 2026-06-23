/// The compile-time flag to look up the MapTiler API key.
///
/// Pass at build time:
/// ```sh
/// flutter run --dart-define=MAPTILER_KEY=your_key_here
/// ```
const String kMaptilerKey = String.fromEnvironment('MAPTILER_KEY');

/// Full MapTiler style URL; falls back to OpenFreeMap when no key is set.
String get maptilerOutdoorStyleUrl {
  if (kMaptilerKey.isEmpty) {
    return kFallbackStyleUrl;
  }
  return 'https://api.maptiler.com/maps/outdoor-v4/style.json?key=$kMaptilerKey';
}

/// Fallback raster-tile style used when no MapTiler key is provided.
const String kFallbackStyleUrl =
    'https://tiles.openfreemap.org/styles/liberty/style.json';
