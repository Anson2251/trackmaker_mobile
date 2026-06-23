import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_controller.dart';
import '../../application/tracking/tracking_state.dart';
import 'tracker_map.dart' show trackerMapWidgetProvider;

final class TrackerPage extends ConsumerWidget {
  const TrackerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TrackingState state = ref.watch(trackingControllerProvider);
    final TrackingController controller = ref.read(
      trackingControllerProvider.notifier,
    );

    return Stack(
      children: <Widget>[
        // Full-screen map
        ref.watch(trackerMapWidgetProvider),

        // Top status bar
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: _StatusBanner(state: state),
        ),

        // Center recording button
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: _RecordButton(
              isRecording: state.isRecording,
              onPressed: state.isRecording
                  ? controller.stopTracking
                  : controller.startTracking,
            ),
          ),
        ),

        // Error snackbar
        if (state.lastErrorMessage case final String message)
          Positioned(
            top: 64,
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
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                      onPressed: controller.dismissError,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.state});

  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final int pointCount = state.activeRoute?.points.length ?? 0;
    final int routeCount = state.routes.length;

    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: <Widget>[
            Icon(
              state.isRecording
                  ? Icons.fiber_manual_record
                  : Icons.stop_circle_outlined,
              color: state.isRecording ? Colors.red : Colors.grey,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              state.isRecording ? 'Recording' : 'Idle',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Spacer(),
            Text('$routeCount routes'),
            if (state.isRecording) ...<Widget>[
              const SizedBox(width: 8),
              Text('$pointCount pts'),
            ],
          ],
        ),
      ),
    );
  }
}

final class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.isRecording, required this.onPressed});

  final bool isRecording;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 72,
    height: 72,
    child: Material(
      elevation: 4,
      shape: const CircleBorder(),
      color: isRecording ? Colors.red : Theme.of(context).colorScheme.primary,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Icon(
          isRecording ? Icons.stop : Icons.fiber_manual_record,
          color: Colors.white,
          size: 36,
        ),
      ),
    ),
  );
}
