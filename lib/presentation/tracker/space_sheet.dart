import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/tracking/tracking_providers.dart';
import '../../application/tracking/tracking_service.dart';
import '../../application/tracking/tracking_state.dart';
import '../../domain/space/space.dart';
import '../../domain/tracking/track_route.dart';

const double _collapsedPixels = 42.0;
const double _expandedFraction = 0.45;

final class SpaceSheet extends ConsumerStatefulWidget {
  const SpaceSheet({super.key});

  @override
  ConsumerState<SpaceSheet> createState() => _SpaceSheetState();
}

final class _SpaceSheetState extends ConsumerState<SpaceSheet> {
  double _fraction = 0.0;
  bool _snapping = false;

  void _onDragUpdate(DragUpdateDetails d) {
    setState(() {
      _fraction = (_fraction + d.delta.dy / MediaQuery.of(context).size.height)
          .clamp(0.0, _expandedFraction);
      _snapping = false;
    });
  }

  void _onDragEnd(DragEndDetails d) {
    const double midpoint = _expandedFraction / 2;
    setState(() {
      _fraction = _fraction > midpoint ? _expandedFraction : 0.0;
      _snapping = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TrackingState state =
        ref.watch(trackingStateProvider).valueOrNull ?? TrackingState.initial();
    final TrackingService service = ref.read(trackingServiceProvider);
    final double screenH = MediaQuery.of(context).size.height;
    final double safeTop = MediaQuery.of(context).padding.top;
    final bool isExpanded = _fraction >= _expandedFraction * 0.8;

    return AnimatedContainer(
      duration: _snapping ? const Duration(milliseconds: 250) : Duration.zero,
      curve: Curves.easeInOut,
      height: max(_collapsedPixels + safeTop, screenH * _fraction + safeTop),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: GestureDetector(
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        behavior: HitTestBehavior.translucent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isExpanded) ...[
              _buildSpaceHeader(state, safeTop: safeTop),
              const Divider(height: 1),
              _buildSpaceNotesEditor(state, service),
              const Divider(height: 1),
              Expanded(child: _buildRouteList(state)),
              _buildDragHandle(),
            ] else ...[
              _buildSpaceHeader(state, safeTop: safeTop),
              _buildDragHandle(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDragHandle() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey.shade400,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );

  Widget _buildSpaceHeader(TrackingState state, {required double safeTop}) {
    final Space? space = state.currentSpace;
    final int routeCount = space?.routeCount ?? 0;
    final int pointCount = state.activeRoute?.points.length ?? 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, safeTop + 2, 16, 2),
      child: Row(
        children: <Widget>[
          const Icon(Icons.folder_outlined, size: 18),
          const SizedBox(width: 8),
          Text(
            space?.name ?? 'No space',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (state.isRecording)
            Text(
              'recording · $pointCount pts',
              style: Theme.of(context).textTheme.labelSmall,
            )
          else
            Text(
              '$routeCount routes',
              style: Theme.of(context).textTheme.labelSmall,
            ),
        ],
      ),
    );
  }

  Widget _buildSpaceNotesEditor(
    TrackingState state,
    TrackingService service,
  ) {
    final Space? space = state.currentSpace;
    final String? currentNotes = space?.notes;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: TextEditingController(text: currentNotes ?? '')
          ..selection = TextSelection.fromPosition(
            TextPosition(offset: (currentNotes ?? '').length),
          ),
        decoration: const InputDecoration(
          hintText: 'Add a note about this space…',
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
        style: Theme.of(context).textTheme.bodySmall,
        maxLines: 3,
        minLines: 1,
        onChanged: (final String value) => service.updateSpaceNotes(value),
      ),
    );
  }

  Widget _buildRouteList(TrackingState state) {
    final List<TrackRoute> routes = state.routes;
    if (routes.isEmpty) {
      return Center(
        child: Text(
          'No routes yet. Start recording to create one.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey,
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: routes.map(
        (final TrackRoute route) => _RouteTile(route: route),
      ).toList(),
    );
  }
}

final class _RouteTile extends StatelessWidget {
  const _RouteTile({required this.route});

  final TrackRoute route;

  @override
  Widget build(BuildContext context) {
    final String distance = route.formattedDistance;
    final bool hasNotes = route.notes != null && route.notes!.isNotEmpty;

    return ListTile(
      dense: true,
      leading: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: Color(int.parse(route.style.color.replaceFirst('#', '0xFF'))),
          shape: BoxShape.circle,
        ),
      ),
      title: Text(
        route.name,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      subtitle: Text(
        distance,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Colors.grey,
        ),
      ),
      trailing: hasNotes
          ? const Icon(Icons.notes, size: 18)
          : const Icon(Icons.notes_outlined, size: 18),
    );
  }
}
