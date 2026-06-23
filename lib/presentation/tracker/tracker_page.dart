import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_providers.dart';
import '../../application/tracking/tracking_service.dart';
import '../../application/tracking/tracking_state.dart';
import 'space_sheet.dart';
import 'tracker_map.dart' show trackerMapWidgetProvider;

final class TrackerPage extends ConsumerWidget {
  const TrackerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TrackingState state =
        ref.watch(trackingStateProvider).valueOrNull ?? TrackingState.initial();
    final TrackingService service = ref.read(trackingServiceProvider);

    return Stack(
      children: <Widget>[
        // Full-screen map
        ref.watch(trackerMapWidgetProvider),

        // Top space card (floats over the map via Transform.flip)
        const SpaceSheet(),

        // Error banner
        if (state.lastErrorMessage case final String message)
          Positioned(
            top: 60,
            left: 16,
            right: 16,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        message,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: service.dismissError,
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Bottom: recording button or stats card
        if (state.isRecording)
          _RecordingStatsCard(
            isPaused: state.isPaused,
            distance: state.activeRoute?.formattedDistance ?? '0 m',
            pointCount: state.activeRoute?.points.length ?? 0,
            onPause: state.isPaused ? service.resumeTracking : service.pauseTracking,
            onStop: service.stopTracking,
          )
        else
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: _RecordButton(onPressed: service.startTracking),
            ),
          ),
      ],
    );
  }
}

final class _RecordingStatsCard extends StatelessWidget {
  const _RecordingStatsCard({
    required this.isPaused,
    required this.distance,
    required this.pointCount,
    required this.onPause,
    required this.onStop,
  });

  final bool isPaused;
  final String distance;
  final int pointCount;
  final VoidCallback onPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Positioned(
    bottom: 32,
    left: 16,
    right: 16,
    child: Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(16),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                _Stat(label: 'Dist', value: distance),
                const _Stat(label: 'Time', value: '--:--'),
                const _Stat(label: 'Vavg', value: '--'),
                const _Stat(label: 'Vmax', value: '--'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _RoundIconButton(
                  icon: isPaused ? Icons.play_arrow : Icons.pause,
                  onPressed: onPause,
                ),
                const SizedBox(width: 24),
                _RoundIconButton(
                  icon: Icons.stop,
                  color: Colors.red,
                  onPressed: onStop,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

final class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: <Widget>[
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: Colors.grey),
        ),
      ],
    ),
  );
}

final class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color effectiveColor =
        color ?? Theme.of(context).colorScheme.primary;
    return Material(
      elevation: 2,
      shape: const CircleBorder(),
      color: effectiveColor,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}

final class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 72,
    height: 72,
    child: Material(
      elevation: 4,
      shape: const CircleBorder(),
      color: Theme.of(context).colorScheme.primary,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: const Icon(
          Icons.fiber_manual_record,
          color: Colors.white,
          size: 36,
        ),
      ),
    ),
  );
}
