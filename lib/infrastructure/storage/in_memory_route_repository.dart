import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/tracking/track_route.dart';
import 'route_repository.dart';

final class InMemoryRouteRepository implements RouteRepository {
  InMemoryRouteRepository();

  final List<TrackRoute> _routes = <TrackRoute>[];

  @override
  Future<Result<List<TrackRoute>, AppError>> listRoutes() async =>
      Ok(List<TrackRoute>.unmodifiable(_routes));

  @override
  Future<Result<void, AppError>> saveRoute(TrackRoute route) async {
    _routes
      ..removeWhere((final element) => element.id == route.id)
      ..insert(0, route);
    return const Ok(null);
  }
}
