# TrackMaker Mobile — Architecture

## Overview

TrackMaker Mobile is an iOS-first Flutter application for recording GPS
tracks, saving them locally, and reviewing them later.  The old Vue.js
codebase is archived and is **not** a reference.

The architecture follows a **layered** approach with **stream-first** state
management.  There are no BLoCs, no redux, and no `setState` for business
state — just plain Dart classes, `BehaviorSubject` hot streams, and
Riverpod for DI/wiring.

---

## Layer Layout

```
lib/
├── app/                      # App shell, bootstrap, provider overrides
│   ├── bootstrap/bootstrap.dart
│   ├── trackmaker_app.dart
│   └── ...
├── core/                     # Pure utilities & primitives (zero infra dep)
│   ├── config/map_config.dart
│   ├── error/app_error.dart
│   ├── result/result.dart
│   └── stream/cold_stream.dart
├── domain/                   # Business logic, entity models (zero dep)
│   ├── location/location_fix.dart
│   ├── tracking/track_point.dart
│   ├── tracking/track_route.dart
│   └── settings/app_settings.dart
├── application/              # Use-case orchestration, event bus
│   └── tracking/
│       ├── tracking_service.dart      ← BehaviorSubject-backed service
│       ├── tracking_state.dart        ← Immutable state snapshot
│       ├── tracking_event.dart        ← Sealed event hierarchy
│       ├── tracking_event_bus.dart    ← ColdStream event bus
│       └── tracking_providers.dart    ← All Riverpod providers
├── infrastructure/           # Platform adapters, persistence
│   ├── location/
│   │   ├── location_repository.dart
│   │   ├── geolocator_location_repository.dart
│   │   ├── permission_service.dart
│   │   └── geolocator_permission_service.dart
│   ├── storage/
│   │   ├── route_repository.dart
│   │   └── in_memory_route_repository.dart
│   └── map/                  # (reserved for future MapLibre facade)
└── presentation/             # Flutter widgets (no business logic)
    ├── shell/app_shell.dart
    ├── tracker/
    │   ├── tracker_page.dart
    │   ├── tracker_map.dart
    │   └── map/
    │       ├── map_command.dart
    │       └── tracker_map_command_factory.dart
    └── routes/               # (to be built)
```

### Layer rules

| Layer | May import from |
|-------|----------------|
| `core/` | nothing in the project |
| `domain/` | `core/` |
| `application/` | `core/`, `domain/`, `infrastructure/` |
| `infrastructure/` | `core/`, `domain/` |
| `presentation/` | `application/`, `core/`, `domain/` |
| `presentation/` MUST NOT import `infrastructure/` directly |

---

## Core Conventions

### `Result<T, E>` (`core/result/result.dart`)

A sealed class with two variants: `Ok<T, E>` and `Err<T, E>`.

```dart
final Result<int, String> result = Ok(42);

result.match(
  ok: (final value) => print(value),
  err: (final error) => print(error),
);

// Chaining
result.map((v) => v * 2).andThen(...);
```

**Rule**: Business errors (permission denied, persistence failure, service
unavailable) are returned as `Err`.  Exceptions (`throw`) are reserved for
programmer mistakes (missing override, impossible state).

### `ColdStream<T>` (`core/stream/cold_stream.dart`)

```dart
typedef ColdStream<T> = Stream<T> Function();
```

A lazily-invoked stream factory.  Each caller gets an independent
subscription.  Used for the event bus where we want "subscribe on demand"
semantics.

### `AppError` (`core/error/app_error.dart`)

```dart
enum ErrorKind {
  unexpected,
  validation,
  permissionDenied,
  permanentlyDenied,
  unavailable,
  persistence,
}

final class AppError { ... }
```

Every `Err` carries an `AppError` with a machine-readable `kind` and a
human-readable `message`.

---

## Domain Models

### `LocationFix`
- `latitude`, `longitude`, `timestamp`
- `source`: `gps | fused | replay`
- Optional: `accuracy`, `verticalAccuracy`, `altitude`, `heading`, `headingAccuracy`, `speed`, `speedAccuracy`

### `TrackPoint`
- `latitude`, `longitude`, `recordedAt`
- Optional: `accuracy`, `altitude`, `heading`, `speed`
- Factory: `TrackPoint.fromLocationFix(LocationFix)`

### `TrackRoute`
- `id`, `name`, `createdAt`, `updatedAt`
- `points: List<TrackPoint>`
- `recordedDuration: Duration` (currently `Duration.zero` — not yet tracked)

---

## Stream Architecture (The "Three Streams")

There are three independent stream sources.  Understanding their roles and
interactions is critical.

```mermaid
flowchart TD
    subgraph Infrastructure
        GPS[Geolocator platform]
        GL["GeolocatorLocationRepository<br/>(BehaviorSubject)"]
    end

    subgraph Application
        Svc["TrackingService<br/>(BehaviorSubject)"]
        EB["TrackingEventBus<br/>(broadcast StreamController)"]
    end

    subgraph Presentation
        F["TrackerMapCommandFactory<br/>(Rx.merge)"]
        M["MapLibreMapController"]
        UI["tracker_page.dart"]
    end

    GPS -- "getPositionStream" --> GL
    GL -- "watchLocation()" --> Svc
    GL -- "watchLocation()" --> F

    Svc -- "_state.add()" --> UI
    Svc -- "publish()" --> EB

    EB -- "stream()" --> F

    F -- "MapCommand" --> M
```

### Stream 1 — Location Hot Stream

- **Source**: `Geolocator.getPositionStream()`
- **Backed by**: `BehaviorSubject<Result<LocationFix, AppError>>` (static,
  shared globally)
- **Start**: First call to `watchLocation()` triggers `_ensureStarted()`
- **Behaviour**: Never closes.  Errors are mapped to `Err` and the stream
  continues (`cancelOnError: false`).
- **Consumed by**:
  - `TrackingService._onLocationEvent` (during recording)
  - `TrackerMapCommandFactory._onLocationFixes` (for marker + focus)

### Stream 2 — Event Bus (Cold)

- **Source**: `TrackingEventBus`
- **Backed by**: `StreamController<TrackingEvent>.broadcast()`
- **Events**:
  - `TrackingStarted(TrackRoute)`
  - `TrackingStopped(TrackRoute)`
  - `TrackingLocationReceived(LocationFix, TrackRoute)`
  - `TrackingFailed(AppError)`
- **Consumed by**: `TrackerMapCommandFactory` (drives route overlay commands)

### Stream 3 — State Hot Stream

- **Source**: `TrackingService._state`
- **Backed by**: `BehaviorSubject<TrackingState>.seeded(...)`
- **Exposed via**: `trackingStateProvider` (`StreamProvider<TrackingState>`)
- **Consumed by**: `AppShell`, `TrackerPage` (UI rendering)

### Why both state stream and event bus?

| Stream | Purpose | Granularity |
|--------|---------|-------------|
| State stream | UI rendering, `ref.watch` | Full snapshot |
| Event bus | Map command derivation, one-shot side-effects | Per-event semantics |

Long-term the event bus may be absorbed into the state stream if we find
that every event consumer can work from diffs of the state snapshot.

---

## Map Component Architecture

The map is designed as a **command stream consumer**: it doesn't read state
directly; it receives `MapCommand` objects from a merged stream and
executes them.

```text
TrackerMapCommandFactory
  ├── events().asyncExpand(_onEvent)
  └── locationFixes.asyncExpand(_onLocationFixes)
      └── Rx.merge ──→ TrackerMap._runCommand ──→ MapLibreMapController
```

### `MapCommand` hierarchy

| Command | Effect | Source |
|---------|--------|--------|
| `ClearRouteOverlays` | `clearLines() + clearCircles()` | Events |
| `DrawCurrentLocationMarker` | `clearCircles() + addCircle(...)` | Events + location stream |
| `DrawRoutePolyline` | `addLine(...)` | Events |
| `FocusOnLocation` | `moveCamera(...)` | Location stream (first fix) |
| `FollowRoutePoint` | `animateCamera(...)` | Events (during tracking) |
| `IgnoreMapCommand` | No-op | Error fallback |

### Key principle: separation

- **Location stream commands** never clear lines (polylines).  They only
  manage the marker circle.
- **Event commands** may clear everything (`ClearRouteOverlays`) because
  they carry the full state needed to redraw.

---

## Tracking Flow

```mermaid
sequenceDiagram
    participant U as User
    participant UI as tracker_page
    participant S as TrackingService
    participant P as GeolocatorPermissionService
    participant L as GeolocatorLocationRepository

    U->>UI: Tap record button
    UI->>S: startTracking()

    S->>L: ensureServiceEnabled()
    L-->>S: Ok(true) | Err

    S->>P: requestLocationPermission()
    P-->>S: PermissionState.granted | denied

    alt Denied
        S-->>EB: publish TrackingFailed
        S-->>UI: state.lastErrorMessage set
    else Granted
        S->>S: Create TrackRoute
        S->>S: _state.add(isRecording: true, activeRoute: route)
        S-->>EB: publish TrackingStarted(route)
        S->>L: watchLocation().listen(_onLocationEvent)

        loop Every GPS fix
            L-->>S: Result<LocationFix>
            S->>S: Append TrackPoint to route
            S->>S: _state.add(activeRoute: updatedRoute)
            S-->>EB: publish TrackingLocationReceived
        end

        U->>UI: Tap stop button
        UI->>S: stopTracking()
        S->>S: Cancel subscription
        S->>S: saveRoute(route)
        S->>S: _state.add(isRecording: false, routes: [...])
        S-->>EB: publish TrackingStopped(route)
    end
```

---

## Dependencies

| Package | Why | Comment |
|---------|-----|---------|
| `flutter_riverpod` | DI, widget wiring | Only `Provider`, `StreamProvider`; no `StateNotifier` |
| `geolocator` | GPS position stream + permission | Platform channel; works on iOS 13+ |
| `maplibre_gl` | Map rendering | v0.26.2 (the old plugin, not the new FFI package) |
| `rxdart` | `BehaviorSubject`, `Rx.merge` | Only used for hot streams and stream merging |

### Rejected / Failed

- **`maplibre` (new FFI package)** — failed to build on iOS (native assets
  hook couldn't find `Package.resolved`).  Stuck with `maplibre_gl`.
- **`permission_handler`** — iOS `.location` permission returned
  `restricted` / `permanentlyDenied` even when system showed "Allow While
  Using".  Replaced with `Geolocator.checkPermission()`.
- **Swift Package Manager** — disabled via `flutter config
  --no-enable-swift-package-manager` to avoid SPM + CocoaPods conflicts
  with `isar_flutter_libs`.

---

## Configuration

### MapTiler API key

Pass at runtime:

```bash
flutter run -d ios --dart-define=MAPTILER_KEY=your_key_here
```

If no key is provided, the app falls back to OpenFreeMap raster tiles.

---

## Current Limitations (MVP)

1. **No route list / detail pages** — `presentation/routes/` is empty.
2. **Persistence is in-memory** — `InMemoryRouteRepository` loses all data
   on restart.
3. **`recordedDuration` is always `Duration.zero`** — the duration is not
   accumulated during tracking.
4. **No background location** — tracking stops when the app enters
   background.
5. **Camera follow during recording** — implemented but not verified on a
   real device.
6. **Android target** — not tested; iOS-only for MVP.
7. **`TrackingLocationReceived` event carries full route snapshot** — this
   is intentional for the map factory to redraw the polyline, but may be
   redundant if the state stream becomes the primary driver.

---

## What Needs Tests

- `TrackingService` (unit: bootstrap, start/stop tracking, error paths)
- `TrackerMapCommandFactory` (unit: event → command mapping)
- `Result` (unit: already covered)
- `GeolocatorLocationRepository` (integration: needs platform stub)
