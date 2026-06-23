import 'dart:async';

import '../../core/stream/cold_stream.dart';
import 'tracking_event.dart';

final class TrackingEventBus {
  TrackingEventBus();

  final StreamController<TrackingEvent> _controller =
      StreamController<TrackingEvent>.broadcast();

  void publish(TrackingEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  ColdStream<TrackingEvent> stream() =>
      () => _controller.stream;

  Future<void> dispose() => _controller.close();
}
