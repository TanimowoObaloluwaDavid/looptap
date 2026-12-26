import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looptap/models/macro.dart';
import 'package:looptap/screens/home_screen.dart';
import 'package:looptap/services/macro_repository.dart';
import 'package:looptap/services/native_bridge.dart';
import 'package:looptap/state/app_controller.dart';
import 'package:looptap/theme/app_theme.dart';

MacroStroke _tap(int x, int y, int start, {int duration = 70}) => MacroStroke(
  startMs: start,
  durationMs: duration,
  points: [
    MacroPoint(x: x.toDouble(), y: y.toDouble(), t: 0),
    MacroPoint(x: x.toDouble(), y: y.toDouble(), t: duration),
  ],
);

MacroStroke _swipe(
  int x1,
  int y1,
  int x2,
  int y2,
  int start,
  int duration,
) => MacroStroke(
  startMs: start,
  durationMs: duration,
  points: [
    for (var i = 0; i <= 4; i++)
      MacroPoint(
        x: x1 + (x2 - x1) * i / 4,
        y: y1 + (y2 - y1) * i / 4,
        t: (duration * i / 4).round(),
      ),
  ],
);

Macro _sampleMacro({
  required String id,
  required String name,
  required DateTime createdAt,
  required List<MacroStroke> strokes,
}) {
  final end = strokes.fold<int>(0, (m, s) => s.endMs > m ? s.endMs : m);
  return Macro(
    id: id,
    name: name,
    createdAt: createdAt,
    durationMs: end,
    screenWidth: 1080,
    screenHeight: 2400,
    strokes: strokes,
  );
}

class FakeNativeBridge extends NativeBridge {
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();

  bool engineEnabled = true;

  Map<String, dynamic> _status() => {
    'engine': engineEnabled,
    'state': 'idle',
    'mode': null,
    'loop': 0,
    'loops': -1,
    'strokeCount': 0,
    'secondsLeft': 0,
  };

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Future<bool> isEngineEnabled() async => engineEnabled;

  @override
  Future<Map<String, dynamic>> getStatus() async => _status();

  @override
  Future<String?> getLastRecording() async => null;

  @override
  Future<bool> startRecording({
    int countdownMs = 4000,
    bool manualStart = false,
  }) async => true;

  @override
  Future<void> stopRecording() async {}

  @override
  Future<bool> startPlayback({
    required String macroJson,
    required String optionsJson,
  }) async => true;

  @override
  Future<void> stopPlayback() async {}

  @override
  Future<void> openAccessibilitySettings() async {}

  @override
  Future<void> openAppDetails() async {}

  @override
  Future<void> minimizeApp() async {}

  Future<void> dispose() => _events.close();
}

class InMemoryMacroRepository extends MacroRepository {
  InMemoryMacroRepository(this.stored, this.settings);

  final List<Macro> stored;
  StoredSettings settings;

  @override
  Future<List<Macro>> loadMacros() async => [...stored];

  @override
  Future<StoredSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(StoredSettings next) async {
    settings = next;
  }

  @override
  Future<void> saveMacro(Macro macro) async {
    stored.removeWhere((m) => m.id == macro.id);
    stored.add(macro);
  }

  @override
  Future<void> deleteMacro(String id) async {
    stored.removeWhere((m) => m.id == id);
  }
}

Future<void> _loadFonts() async {
  final space = FontLoader('SpaceGrotesk')
    ..addFont(rootBundle.load('assets/fonts/SpaceGrotesk.ttf'));
  final mono = FontLoader('JetBrainsMono')
    ..addFont(rootBundle.load('assets/fonts/JetBrainsMono.ttf'));
  await Future.wait([space.load(), mono.load()]);

  // Material icons live in the Flutter SDK cache and are not part of the
  // project asset bundle, so load them explicitly for the screenshot run.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final iconFile = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    if (iconFile.existsSync()) {
      final bytes = iconFile.readAsBytesSync();
      final icons = FontLoader('MaterialIcons')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await icons.load();
    }
  }
}

Future<void> _settle(WidgetTester tester, {int frames = 10}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _saveShot(
  WidgetTester tester,
  GlobalKey key,
  String relativePath, {
  double pixelRatio = 3.0,
}) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(
    () => boundary.toImage(pixelRatio: pixelRatio),
  );
  final data = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.png),
  );
  final file = File(relativePath);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(data!.buffer.asUint8List());
  // ignore: avoid_print
  print('wrote ${file.path} (${data.lengthInBytes} bytes)');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('captures README screenshots from the real UI', (tester) async {
    await tester.binding.setSurfaceSize(const Size(411, 914));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _loadFonts();

    final morning = _sampleMacro(
      id: 'rec_morning',
      name: 'Morning check-in',
      createdAt: DateTime.utc(2026, 12, 24, 8, 15),
      strokes: [
        _tap(300, 820, 0),
        _tap(620, 1640, 520, duration: 90),
        _swipe(810, 1940, 280, 760, 1180, 420),
        _tap(742, 1180, 2260),
        _tap(420, 1420, 2780, duration: 620),
        _tap(760, 1680, 3780),
      ],
    );
    final night = _sampleMacro(
      id: 'rec_night',
      name: 'Night scroll',
      createdAt: DateTime.utc(2026, 12, 23, 22, 40),
      strokes: [
        _swipe(540, 1900, 540, 700, 0, 380),
        _tap(330, 1100, 760),
        _swipe(780, 1860, 190, 640, 1320, 480),
        _tap(520, 1520, 2240),
        _tap(760, 1760, 2880),
      ],
    );
    final coffee = _sampleMacro(
      id: 'rec_coffee',
      name: 'Coffee order',
      createdAt: DateTime.utc(2026, 12, 21, 9, 5),
      strokes: [
        _tap(410, 720, 0),
        _tap(640, 980, 480),
        _swipe(520, 1840, 520, 1260, 1100, 360),
        _tap(520, 1560, 2120),
      ],
    );

    final native = FakeNativeBridge();
    final repo = InMemoryMacroRepository(
      [morning, night, coffee],
      const StoredSettings(
        activeMacroId: 'rec_morning',
        playback: PlaybackOptions(
          loopMode: LoopMode.count,
          loopCount: 3,
          speed: 1.0,
          repeatDelayMs: 250,
        ),
      ),
    );
    final controller = AppController(native: native, repository: repo);
    addTearDown(() async {
      controller.dispose();
      await native.dispose();
    });

    await controller.init();
    await controller.refreshEngine();

    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          title: 'LoopTap',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: HomeScreen(controller: controller),
        ),
      ),
    );
    await _settle(tester, frames: 14);

    await _saveShot(tester, key, 'docs/images/screenshots/studio.png');

    // Scroll down to the playback rules card.
    await tester.ensureVisible(find.text('PLAYBACK RULES'));
    await _settle(tester, frames: 8);
    await _saveShot(tester, key, 'docs/images/screenshots/studio-rules.png');

    // Library tab.
    await tester.tap(find.text('Library'));
    await _settle(tester, frames: 10);
    await _saveShot(tester, key, 'docs/images/screenshots/library.png');

    // Guide tab.
    await tester.tap(find.text('Guide'));
    await _settle(tester, frames: 10);
    await _saveShot(tester, key, 'docs/images/screenshots/guide.png');

    expect(tester.takeException(), isNull);
  });
}
