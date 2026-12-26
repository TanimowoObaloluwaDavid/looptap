import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looptap/models/macro.dart';
import 'package:looptap/theme/app_theme.dart';
import 'package:looptap/widgets/macro_preview.dart';

Macro buildMacro() => Macro(
  id: 'rec_test',
  name: 'Take 1',
  createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
  durationMs: 1200,
  screenWidth: 1080,
  screenHeight: 2400,
  strokes: const [
    MacroStroke(
      startMs: 0,
      durationMs: 70,
      points: [
        MacroPoint(x: 300, y: 800, t: 0),
        MacroPoint(x: 300, y: 800, t: 70),
      ],
    ),
    MacroStroke(
      startMs: 600,
      durationMs: 300,
      points: [
        MacroPoint(x: 200, y: 1600, t: 0),
        MacroPoint(x: 500, y: 1600, t: 150),
        MacroPoint(x: 800, y: 1600, t: 300),
      ],
    ),
  ],
);

void main() {
  test('macro survives JSON round-trip and classifies strokes', () {
    final macro = buildMacro();
    final restored = Macro.fromJson(macro.toJson());

    expect(restored.id, 'rec_test');
    expect(restored.strokes.length, 2);
    expect(restored.strokes.first.points.first.x, 300);
    expect(macro.strokes.first.kind, StrokeKind.tap);
    expect(macro.strokes.last.kind, StrokeKind.swipe);
    expect(macro.actionSummary, '1 tap · 1 swipe');
    expect(restored.durationMs, 1200);
  });

  test('playback options describe their loop rules', () {
    const defaults = PlaybackOptions();
    expect(defaults.loopSummary, contains('3 loops'));
    expect(defaults.speedLabel, '1×');
    expect(defaults.toNativeJson()['mode'], 'count');

    const timed = PlaybackOptions(
      loopMode: LoopMode.timed,
      durationSeconds: 60,
    );
    expect(timed.loopSummary, contains('1m'));
    expect(timed.toNativeJson()['durationMs'], 60000);

    const fast = PlaybackOptions(speed: 2.0, loopMode: LoopMode.endless);
    expect(fast.loopSummary, contains('STOP'));
    expect(fast.toNativeJson()['mode'], 'infinite');

    final restored = PlaybackOptions.fromStorageJson(fast.toStorageJson());
    expect(restored.loopMode, LoopMode.endless);
    expect(restored.speed, 2.0);
  });

  testWidgets('macro preview paints without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(411, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                MacroPreview(macro: buildMacro()),
                const SizedBox(height: 16),
                SizedBox(
                  width: 64,
                  height: 96,
                  child: CustomPaint(
                    painter: MacroMapPainter(macro: buildMacro()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('MOTION MAP'), findsOneWidget);
    expect(find.text('Tap  ·  +0s'), findsOneWidget);
    expect(find.text('Swipe  ·  +0.6s'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
