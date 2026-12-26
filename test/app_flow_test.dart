import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looptap/models/macro.dart';
import 'package:looptap/screens/home_screen.dart';
import 'package:looptap/services/macro_repository.dart';
import 'package:looptap/services/native_bridge.dart';
import 'package:looptap/state/app_controller.dart';
import 'package:looptap/theme/app_theme.dart';

String sampleRecordingJson(
  String id, {
  String createdAt = '2026-12-26T09:30:00.000Z',
}) {
  return jsonEncode({
    'id': id,
    'createdAt': createdAt,
    'durationMs': 1200,
    'screenWidth': 1080,
    'screenHeight': 2400,
    'strokes': [
      {
        'startMs': 0,
        'endMs': 70,
        'points': [
          {'x': 300.0, 'y': 800.0, 't': 0},
          {'x': 300.0, 'y': 800.0, 't': 70},
        ],
      },
      {
        'startMs': 500,
        'endMs': 700,
        'points': [
          {'x': 200.0, 'y': 1600.0, 't': 0},
          {'x': 500.0, 'y': 1600.0, 't': 350},
          {'x': 800.0, 'y': 1600.0, 't': 700},
        ],
      },
    ],
  });
}

class FakeNativeBridge extends NativeBridge {
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();

  bool engineEnabled = false;
  String state = 'idle';
  String? mode;
  int secondsLeft = 0;
  int loop = 0;
  int loops = -1;
  int strokeCount = 0;
  int minimizeCalls = 0;
  int openSettingsCalls = 0;
  int appInfoCalls = 0;
  int startRecordingCalls = 0;
  int startPlaybackCalls = 0;
  String? lastRecording;
  Map<String, dynamic>? lastMacro;
  Map<String, dynamic>? lastOptions;

  Map<String, dynamic> _status() => {
    'engine': engineEnabled,
    'state': state,
    'mode': mode,
    'loop': loop,
    'loops': loops,
    'strokeCount': strokeCount,
    'secondsLeft': secondsLeft,
  };

  void emit(Map<String, dynamic> event) {
    if (!_events.isClosed) _events.add(event);
  }

  void beginRecordingFromPill() {
    state = 'recording';
    mode = 'record';
    secondsLeft = 0;
    strokeCount = 0;
    emit(_status());
  }

  void beginPlaybackFromPill() {
    state = 'playing';
    mode = 'play';
    secondsLeft = 0;
    loop = 1;
    emit(_status());
  }

  void finishRecording(String json) {
    lastRecording = json;
    state = 'idle';
    mode = null;
    secondsLeft = 0;
    emit({..._status(), 'event': 'recordingFinished', 'recording': json});
  }

  void finishPlayback({String reason = 'completed', int totalLoops = 1}) {
    state = 'idle';
    mode = null;
    loop = 0;
    loops = totalLoops;
    secondsLeft = 0;
    emit({..._status(), 'event': 'playbackFinished', 'reason': reason});
  }

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Future<bool> isEngineEnabled() async => engineEnabled;

  @override
  Future<Map<String, dynamic>> getStatus() async => _status();

  @override
  Future<bool> startRecording({
    int countdownMs = 4000,
    bool manualStart = false,
  }) async {
    startRecordingCalls++;
    if (state != 'idle') return false;
    state = 'countdown_record';
    mode = 'record';
    secondsLeft = manualStart ? 0 : (countdownMs / 1000).ceil();
    emit(_status());
    return true;
  }

  @override
  Future<void> stopRecording() async {
    if (state == 'countdown_record' || state == 'recording') {
      state = 'idle';
      mode = null;
      secondsLeft = 0;
      emit({..._status(), 'event': 'recordingCancelled'});
    }
  }

  @override
  Future<bool> startPlayback({
    required String macroJson,
    required String optionsJson,
  }) async {
    startPlaybackCalls++;
    if (state != 'idle') return false;
    lastMacro = Map<String, dynamic>.from(jsonDecode(macroJson) as Map);
    lastOptions = Map<String, dynamic>.from(jsonDecode(optionsJson) as Map);
    state = 'countdown_play';
    mode = 'play';
    final manualStart = lastOptions!['manualStart'] == true;
    secondsLeft = manualStart
        ? 0
        : ((lastOptions!['countdownMs'] as num) / 1000).ceil();
    loops = lastOptions!['mode'] == 'count'
        ? lastOptions!['loopCount'] as int
        : -1;
    emit(_status());
    return true;
  }

  @override
  Future<void> stopPlayback() async {
    if (state == 'countdown_play' || state == 'playing') {
      finishPlayback(reason: 'stopped');
    }
  }

  @override
  Future<String?> getLastRecording() async => lastRecording;

  @override
  Future<void> openAccessibilitySettings() async {
    openSettingsCalls++;
  }

  @override
  Future<void> openAppDetails() async {
    appInfoCalls++;
  }

  @override
  Future<void> minimizeApp() async {
    minimizeCalls++;
  }

  Future<void> dispose() => _events.close();
}

class InMemoryMacroRepository extends MacroRepository {
  List<Macro> stored = [];
  StoredSettings settings = const StoredSettings();
  int saveCount = 0;

  @override
  Future<List<Macro>> loadMacros() async => [...stored];

  @override
  Future<void> saveMacro(Macro macro) async {
    saveCount++;
    stored.removeWhere((m) => m.id == macro.id);
    stored.add(macro);
  }

  @override
  Future<void> deleteMacro(String id) async {
    stored.removeWhere((m) => m.id == id);
  }

  @override
  Future<StoredSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(StoredSettings next) async {
    settings = next;
  }
}

Future<void> settleFrames(
  WidgetTester tester, {
  int frames = 6,
  int stepMs = 100,
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(Duration(milliseconds: stepMs));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppController without any device', () {
    late FakeNativeBridge native;
    late InMemoryMacroRepository repo;
    late AppController controller;

    setUp(() async {
      native = FakeNativeBridge();
      repo = InMemoryMacroRepository();
      controller = AppController(native: native, repository: repo);
      await controller.init();
    });

    tearDown(() async {
      controller.dispose();
      await native.dispose();
    });

    test('loads with the engine off and blocks recording politely', () async {
      expect(controller.loading, isFalse);
      expect(controller.engineEnabled, isFalse);
      expect(controller.macros, isEmpty);
      expect(controller.canRecord, isFalse);

      final error = await controller.startRecording();
      expect(error, contains('Accessibility settings'));
      expect(native.startRecordingCalls, 0);
      expect(controller.engineState, 'idle');
    });

    test(
      'records, ingests once, saves, and replays with chosen rules',
      () async {
        native.engineEnabled = true;
        await controller.refreshEngine();
        expect(controller.engineEnabled, isTrue);
        expect(controller.canRecord, isTrue);

        final recordError = await controller.startRecording();
        expect(recordError, isNull);
        expect(native.startRecordingCalls, 1);
        expect(native.minimizeCalls, 1);
        expect(controller.engineState, 'countdown_record');
        expect(controller.isRecording, isTrue);
        expect(controller.secondsLeft, 0);

        // While busy, a second tap cannot start another session.
        expect(await controller.startRecording(), contains('already running'));

        // The pill's START button moves the native engine into live capture.
        native.beginRecordingFromPill();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.engineState, 'recording');
        expect(controller.isRecording, isTrue);

        // Native side announces the finished capture. Both the event and the
        // recover-on-resume path must ingest it exactly once.
        native.finishRecording(sampleRecordingJson('rec_1'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await controller.onResume();

        expect(controller.macros.length, 1);
        expect(controller.activeMacro?.id, 'rec_1');
        expect(controller.activeMacro?.name, 'Take 1');
        expect(controller.engineState, 'idle');
        expect(repo.stored.length, 1);
        expect(repo.settings.consumedRecordingIds, contains('rec_1'));

        controller.updatePlayback(
          const PlaybackOptions(
            loopMode: LoopMode.count,
            loopCount: 4,
            speed: 2.0,
            repeatDelayMs: 500,
          ),
        );
        expect(repo.settings.playback.loopCount, 4);

        final playError = await controller.startPlayback();
        expect(playError, isNull);
        expect(native.startPlaybackCalls, 1);
        expect(native.minimizeCalls, 2);
        expect(native.lastMacro?['id'], 'rec_1');
        expect(native.lastOptions, {
          'mode': 'count',
          'loopCount': 4,
          'durationMs': 60000,
          'speed': 2.0,
          'repeatDelayMs': 500,
          'countdownMs': 3000,
          'manualStart': true,
        });
        expect(controller.engineState, 'countdown_play');
        expect(controller.isPlaying, isTrue);
        expect(controller.secondsLeft, 0);

        // The engine stays parked until the pill's START is tapped.
        native.beginPlaybackFromPill();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.engineState, 'playing');
        expect(controller.loop, 1);

        native.finishPlayback(reason: 'completed', totalLoops: 4);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.engineState, 'idle');
        expect(controller.isPlaying, isFalse);

        // A deleted take must not come back through the resume recovery path.
        await controller.deleteMacro('rec_1');
        expect(controller.macros, isEmpty);
        expect(controller.activeMacro, isNull);
        expect(repo.stored, isEmpty);
        await controller.onResume();
        expect(controller.macros, isEmpty);
      },
    );

    test(
      'auto-names takes, renames, persists settings, and restores state',
      () async {
        native.engineEnabled = true;
        await controller.refreshEngine();

        native.finishRecording(
          sampleRecordingJson('rec_a', createdAt: '2026-12-26T09:30:00.000Z'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        native.finishRecording(
          sampleRecordingJson('rec_b', createdAt: '2026-12-26T10:30:00.000Z'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(controller.macros.map((m) => m.name), ['Take 2', 'Take 1']);
        expect(controller.activeMacro?.id, 'rec_b');

        await controller.renameMacro('rec_b', '  Morning taps  ');
        expect(controller.macros.first.name, 'Morning taps');

        await controller.selectMacro('rec_a');
        expect(controller.activeMacroId, 'rec_a');
        expect(repo.settings.activeMacroId, 'rec_a');

        controller.updatePlayback(
          const PlaybackOptions(
            loopMode: LoopMode.timed,
            durationSeconds: 30,
            speed: 1.5,
            repeatDelayMs: 250,
          ),
        );

        // A fresh controller reading the same repository sees the saved state.
        final restored = AppController(native: native, repository: repo);
        await restored.init();
        expect(restored.activeMacroId, 'rec_a');
        expect(restored.playback.loopMode, LoopMode.timed);
        expect(restored.playback.durationSeconds, 30);
        expect(restored.playback.speed, 1.5);
        expect(restored.macros.length, 2);
        restored.dispose();
      },
    );
  });

  group('HomeScreen flow without any device', () {
    testWidgets('onboarding, record, tune rules, play, and stop', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(411, 914));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final native = FakeNativeBridge();
      final repo = InMemoryMacroRepository();
      final controller = AppController(native: native, repository: repo);
      addTearDown(() async {
        controller.dispose();
        await native.dispose();
      });

      await controller.init();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: HomeScreen(controller: controller),
        ),
      );
      await settleFrames(tester);

      // --- Engine off: onboarding is front and centre.
      expect(find.text('Wake the gesture engine'), findsOneWidget);
      expect(find.text('ENGINE OFF'), findsOneWidget);
      expect(find.text('Play macro'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('open_accessibility_settings')),
      );
      await tester.pump();
      expect(native.openSettingsCalls, 1);
      await tester.tap(find.byKey(const ValueKey('open_app_info')));
      await tester.pump();
      expect(native.appInfoCalls, 1);

      // --- User flips the Android switch and comes back.
      native.engineEnabled = true;
      await controller.refreshEngine();
      await settleFrames(tester);
      expect(find.text('ENGINE ON'), findsOneWidget);
      expect(find.text('Wake the gesture engine'), findsNothing);
      expect(find.text('Your stage is empty'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // --- Press Record: app asks native to start, then minimizes.
      await tester.tap(find.byKey(const ValueKey('record_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(native.startRecordingCalls, 1);
      expect(native.minimizeCalls, 1);
      expect(controller.engineState, 'countdown_record');
      expect(find.textContaining('Ready to record'), findsOneWidget);
      expect(find.byKey(const ValueKey('stop_button')), findsOneWidget);

      // --- User opens the target app and taps START on the floating pill.
      native.beginRecordingFromPill();
      await tester.pump();
      expect(find.textContaining('Recording · 0 touches captured'), findsOneWidget);

      // --- Native finishes the capture while LoopTap is in the background.
      native.finishRecording(sampleRecordingJson('rec_1'));
      await settleFrames(tester, frames: 8);
      expect(controller.macros.length, 1);
      expect(find.text('Take 1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('1.2s'), findsNWidgets(2)); // recorded + per loop at 1×
      expect(find.text('Play macro'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // --- Tweak the loop rules.
      await tester.ensureVisible(find.byKey(const ValueKey('loop_minus')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('loop_minus')));
      await tester.pump();
      expect(controller.playback.loopCount, 2);
      expect(find.byKey(const ValueKey('loop_count')), findsOneWidget);

      await tester.ensureVisible(find.text('Timed'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Timed'));
      await settleFrames(tester, frames: 4);
      await tester.ensureVisible(find.byKey(const ValueKey('duration_30')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('duration_30')));
      await tester.pump();
      expect(controller.playback.loopMode, LoopMode.timed);
      expect(controller.playback.durationSeconds, 30);

      await tester.ensureVisible(find.text('Endless'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Endless'));
      await settleFrames(tester, frames: 4);
      expect(controller.playback.loopMode, LoopMode.endless);

      await tester.ensureVisible(find.text('Count'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Count'));
      await settleFrames(tester, frames: 4);
      expect(controller.playback.loopMode, LoopMode.count);

      await tester.ensureVisible(find.byKey(const ValueKey('speed_2.0')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('speed_2.0')));
      await tester.pump();
      expect(controller.playback.speed, 2.0);

      await tester.ensureVisible(find.byKey(const ValueKey('gap_500')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('gap_500')));
      await tester.pump();
      expect(controller.playback.repeatDelayMs, 500);
      expect(tester.takeException(), isNull);

      // --- Press Play: native gets the configured rules, app minimizes.
      await tester.ensureVisible(find.byKey(const ValueKey('play_button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('play_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(native.startPlaybackCalls, 1);
      expect(native.minimizeCalls, 2);
      expect(native.lastOptions?['mode'], 'count');
      expect(native.lastOptions?['loopCount'], 2);
      expect(native.lastOptions?['speed'], 2.0);
      expect(native.lastOptions?['repeatDelayMs'], 500);
      expect(native.lastOptions?['manualStart'], isTrue);
      expect(find.textContaining('Ready to play'), findsOneWidget);

      // --- User opens the target app and taps START on the floating pill.
      native.beginPlaybackFromPill();
      await settleFrames(tester, frames: 6);
      expect(find.textContaining('Playing · loop 1/2'), findsOneWidget);

      // --- Stop via the in-app button while playback is running.
      await tester.ensureVisible(find.byKey(const ValueKey('stop_button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('stop_button')));
      await settleFrames(tester, frames: 6);
      expect(controller.engineState, 'idle');
      expect(native.state, 'idle');
      expect(find.text('Play macro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('library: select, rename, delete, and guide tab', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(411, 914));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final native = FakeNativeBridge();
      final repo = InMemoryMacroRepository()
        ..stored = [
          Macro.fromJson(
            Map<String, dynamic>.from(
              jsonDecode(
                sampleRecordingJson(
                  'rec_old',
                  createdAt: '2026-12-20T08:00:00.000Z',
                ),
              ) as Map,
            )..['name'] = 'Old faithful',
          ),
        ];
      final controller = AppController(native: native, repository: repo);
      addTearDown(() async {
        controller.dispose();
        await native.dispose();
      });

      await controller.init();
      native.engineEnabled = true;
      await controller.refreshEngine();
      native.finishRecording(sampleRecordingJson('rec_new'));

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: HomeScreen(controller: controller),
        ),
      );
      await settleFrames(tester);

      expect(controller.macros.map((m) => m.name), ['Take 1', 'Old faithful']);

      // --- Library tab shows both takes, newest active on top.
      await tester.tap(find.text('Library'));
      await settleFrames(tester, frames: 6);
      expect(find.text('Your saved takes.'), findsOneWidget);
      expect(find.text('ON DECK'), findsOneWidget);
      expect(find.text('Take 1'), findsOneWidget);
      expect(find.text('Old faithful'), findsOneWidget);

      // --- Select the older take: back to Studio, deck updated, choice saved.
      await tester.tap(find.text('Old faithful'));
      await settleFrames(tester, frames: 8);
      expect(controller.activeMacroId, 'rec_old');
      expect(repo.settings.activeMacroId, 'rec_old');
      expect(find.text('Old faithful'), findsWidgets);
      expect(find.text('Your stage is empty'), findsNothing);

      // --- Back to Library for rename + delete.
      await tester.tap(find.text('Library'));
      await settleFrames(tester, frames: 6);
      expect(find.text('Old faithful'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settleFrames(tester, frames: 5);
      await tester.tap(find.text('Rename'));
      await settleFrames(tester, frames: 5);
      expect(find.text('Rename take'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('rename_field')),
        'Morning taps',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('rename_save')));
      await settleFrames(tester, frames: 6);
      expect(controller.macros.any((m) => m.name == 'Morning taps'), isTrue);
      expect(repo.stored.any((m) => m.name == 'Morning taps'), isTrue);
      expect(find.text('Morning taps'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // --- Delete the renamed take through the confirm dialog.
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settleFrames(tester, frames: 5);
      await tester.tap(find.text('Delete'));
      await settleFrames(tester, frames: 5);
      expect(find.textContaining('Morning taps'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('delete_confirm')));
      await settleFrames(tester, frames: 6);
      expect(controller.macros.any((m) => m.name == 'Morning taps'), isFalse);
      expect(repo.stored.any((m) => m.name == 'Morning taps'), isFalse);
      expect(find.text('Morning taps'), findsNothing);
      // The other take (already selected on the deck) is still in the library.
      expect(find.text('Old faithful'), findsOneWidget);
      expect(controller.activeMacroId, 'rec_old');

      // --- Guide tab renders its full content without layout errors.
      await tester.tap(find.text('Guide'));
      await settleFrames(tester, frames: 6);
      expect(find.text('Teach it once.\nLet it run.'), findsOneWidget);
      expect(find.text('Private by design'), findsOneWidget);
      await tester.ensureVisible(find.text('Private by design'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Open Android accessibility settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
