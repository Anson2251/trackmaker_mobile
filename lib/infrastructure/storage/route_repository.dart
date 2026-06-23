import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/tracking/track_route.dart';

abstract interface class RouteRepository {
  Future<Result<List<TrackRoute>, AppError>> listRoutes();

  Future<Result<void, AppError>> saveRoute(TrackRoute route);
}
