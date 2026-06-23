import '../tracking/track_route.dart';

/// A collection of routes that share a context (e.g. "My Space").
///
/// Both the [Space] itself and each contained [TrackRoute] carry their own
/// [notes] and [style] so that notes and styling are independent at each
/// level.
final class Space {
  const Space({
    required this.id,
    required this.name,
    this.notes,
    this.routes = const <TrackRoute>[],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? notes;
  final List<TrackRoute> routes;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get routeCount => routes.length;

  Space copyWith({
    String? id,
    String? name,
    String? notes,
    bool clearNotes = false,
    List<TrackRoute>? routes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Space(
    id: id ?? this.id,
    name: name ?? this.name,
    notes: clearNotes ? null : notes ?? this.notes,
    routes: routes ?? this.routes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
