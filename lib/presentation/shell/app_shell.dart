import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_providers.dart';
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
      ref.read(trackingServiceProvider).bootstrap();
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: TrackerPage(),
  );
}
