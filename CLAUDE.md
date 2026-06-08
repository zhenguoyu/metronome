# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Test Commands

```bash
# Flutter is at /Users/work/flutter/flutter/bin/flutter
export PATH="/Users/work/flutter/flutter/bin:$PATH"

# Proxy (required for Gradle/Android SDK downloads)
export https_proxy=http://127.0.0.1:7897 http_proxy=http://127.0.0.1:7897

# Install dependencies
flutter pub get

# Run all tests
flutter test

# Run specific test
flutter test test/unit/beat_engine_test.dart

# Build debug APK
flutter build apk --debug

# Build release APK
flutter build apk

# Analyze
flutter analyze

# Run on device
flutter run
```

## Architecture

Three-layer architecture with strict separation:

```
UI Layer (Widgets)
  │  watches state via ref.watch(metronomeProvider)
  │  calls methods on ref.read(metronomeProvider.notifier)
  ▼
State Layer (Riverpod StateNotifier)
  MetronomeNotifier ── coordinates BeatEngine + AudioEngine
  MetronomeState    ── immutable snapshot: config, status, currentBeat, driftMs
  │
  ▼
Engine Layer (Pure Dart, no Flutter dependency*)
  BeatEngine    ── state machine (idle/running/paused), beat cycling
  AudioEngine   ── Soundpool wrapper, loads/manages WAV sounds
  TickScheduler ── single-shot Timer with wall-clock drift compensation
```

\* AudioEngine has a practical dependency on `rootBundle` for asset loading, but the engine layer otherwise avoids Flutter.

**Data flow for one beat:**
1. `TickScheduler` timer fires → `BeatEngine._onTick()` → `onTick` callback
2. `MetronomeNotifier._onTick()` → `AudioEngine.playTick()` + `state = copyWith(currentBeat: ...)`
3. UI rebuilds reactively via Riverpod

## Key Patterns

**Dependency injection via Riverpod providers** (`lib/state/metronome_notifier.dart`):
```dart
final audioEngineProvider = Provider<AudioEngine>(...);
final beatEngineProvider = Provider<BeatEngine>(...);
final metronomeProvider = StateNotifierProvider<MetronomeNotifier, MetronomeState>(...);
```

**AudioEngine init must be awaited before use** (`lib/main.dart`):
The AudioEngine is created, `await init()`-ed, and injected via `ProviderScope(overrides: [...])`. If this override is missing, the provider creates an uninitialized AudioEngine that silently returns on `playTick()`.

**State is immutable**: `MetronomeState` uses `copyWith()` for all updates. Widgets watch via `ref.watch(metronomeProvider)`.

**BeatEngine uses MockTickScheduler in tests** (`test/unit/beat_engine_test.dart`): The `TickScheduler` abstract class allows injecting mock timers, avoiding real-time test sleeps.

## Platform Build Notes

- **Java version**: Flutter uses JDK 21. Gradle wrapper was upgraded to 8.7+AGP 8.3 to support this.
- **Build Tools**: `34.0.0` was missing from SDK; the 37.0.0 files were copied in with a patched `source.properties` and `package.xml` to fake the version.
- **`android/` config changes**: `build.gradle` forces `compileSdkVersion 34` + `buildToolsVersion "34.0.0"` for all subprojects. `gradle.properties` has `android.builder.sdkDownload=false` and proxy settings.
- **Android platforms**: Only `android-34` and `android-36.1` are installed. `android-31` was downloaded separately for soundpool plugin compatibility.

## Sound Assets

`tools/generate_sounds.dart` generates 3 WAV files in `assets/sounds/`:
- `strong_tick.wav` — 1200→1000Hz, 25ms, peak 0.9 ("嘀")
- `weak_tick.wav` — 800→600Hz, 25ms, peak 0.7 ("嗒")
- `sub_strong_tick.wav` — 1000→800Hz, 25ms, peak 0.8

Each uses exponential decay envelope + noise transient for a percussive click sound. To regenerate: `dart run tools/generate_sounds.dart`

## Test Patterns

- **mocktail** for mocking (not mockito). Requires `registerFallbackValue()` for type arguments.
- Engine tests inject mock dependencies via constructor. No Riverpod needed in unit tests.
- Widget test wraps `MetronomeApp` in `ProviderScope`. Full audio/engine init requires overriding providers.
