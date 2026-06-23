import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_controller.dart';
import '../../application/tracking/tracking_state.dart';
import '../tracker/tracker_page.dart';

final class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      ref.read(trackingControllerProvider.notifier).bootstrap();
    });
  }

  @override
  Widget build(BuildContext context) {
    final TrackingState state = ref.watch(trackingControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('TrackMaker Mobile')),
      body: state.isBootstrapping
          ? const Center(child: CircularProgressIndicator())
          : const TrackerPage(),
    );
  }
}
