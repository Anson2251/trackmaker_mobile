import 'package:flutter/material.dart';

import '../presentation/shell/app_shell.dart';

final class TrackmakerApp extends StatelessWidget {
  const TrackmakerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TrackMaker Mobile',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
      useMaterial3: true,
    ),
    home: const AppShell(),
  );
}
