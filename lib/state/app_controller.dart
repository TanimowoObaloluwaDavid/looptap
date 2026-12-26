import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/macro.dart';
import '../services/macro_repository.dart';
import '../services/native_bridge.dart';

/// App-wide state: library, playback rules, and the accessibility engine status.
class AppController extends ChangeNotifier {
  AppController({NativeBridge? native, MacroRepository? repository})
    : native = native ?? NativeBridge(),
      _repository = repository ?? MacroRepository();

  final NativeBridge native;
  final MacroRepository _repository;

  StreamSubscription<Map<String, dynamic>>? _subscription;
  bool _disposed = false;
  bool _launching = false;

  bool loading = true;
  bool engineEnabled = false;

  String engineState = 'idle';
  String? engineMode;
  int loop = 0;
  int loops = -1;
  int strokeCount = 0;
  int secondsLeft = 0;

  List<Macro> macros = const [];
  String? activeMacroId;
  PlaybackOptions playback = const PlaybackOptions();

  Set<String> _consumedRecordingIds = <String>{};

  Macro? get activeMacro {
    final id = activeMacroId;
    if (id == null) return null;
    for (final macro in macros) {
      if (macro.id == id) return macro;
    }
    return null;
  }

  bool get isRecording =>
      engineState == 'recording' || engineState == 'countdown_record';
  bool get isPlaying =>
      engineState == 'playing' || engineState == 'countdown_play';
  bool get isCountingDown =>
      engineState == 'countdown_record' || engineState == 'countdown_play';
  bool get isBusy => engineState != 'idle' || _launching;
  bool get launching => _launching;
  bool get canPlay => engineEnabled && activeMacro != null && !isBusy;
  bool get canRecord => engineEnabled && !isBusy;

  Future<void> init() async {
    final loadedMacros = await _repository.loadMacros();
    final settings = await _repository.loadSettings();

    macros = loadedMacros;
    playback = settings.playback;
    _consumedRecordingIds = {...settings.consumedRecordingIds};
    final savedActive = settings.activeMacroId;
    if (savedActive != null && macros.any((m) => m.id == savedActive)) {
      activeMacroId = savedActive;
    } else {
      activeMacroId = macros.isNotEmpty ? macros.first.id : null;
    }

    _subscription = native.events.listen(
      _onEvent,
      onError: (_) {
        // The native side can be torn down during app shutdown; the next
        // resume re-syncs the full status.
      },
    );

    await _syncStatus();
    await _recoverLastRecording();
    loading = false;
    _notify();
  }

  Future<void> onResume() async {
    if (loading) return;
    await _syncStatus();
    await _recoverLastRecording();
    _notify();
  }

  Future<void> refreshEngine() async {
    await _syncStatus();
    await _recoverLastRecording();
    _notify();
  }

  Future<void> _syncStatus() async {
    engineEnabled = await native.isEngineEnabled();
    final status = await native.getStatus();
    _applyStatus(status);
  }

  void _onEvent(Map<String, dynamic> event) {
    final recording = event['recording'];
    if (recording is String) {
      _ingestRecording(recording);
    }
    _applyStatus(event);
    _notify();
  }

  void _applyStatus(Map<String, dynamic> status) {
    engineEnabled = status['engine'] == true;
    engineState = status['state'] as String? ?? 'idle';
    engineMode = status['mode'] as String?;
    loop = (status['loop'] as num?)?.toInt() ?? 0;
    loops = (status['loops'] as num?)?.toInt() ?? -1;
    strokeCount = (status['strokeCount'] as num?)?.toInt() ?? 0;
    secondsLeft = (status['secondsLeft'] as num?)?.toInt() ?? 0;
    if (engineState == 'idle') {
      engineMode = null;
      loop = 0;
      strokeCount = 0;
      secondsLeft = 0;
    }
  }

  Future<void> _recoverLastRecording() async {
    final raw = await native.getLastRecording();
    if (raw == null) return;
    if (_ingestRecording(raw)) {
      _notify();
    }
  }

  /// Converts the native recording into a saved [Macro]. Returns true when it
  /// was new.
  bool _ingestRecording(String rawJson) {
    try {
      final map = Map<String, dynamic>.from(jsonDecode(rawJson) as Map);
      final parsed = Macro.fromJson(map);
      if (parsed.strokes.isEmpty) return false;
      if (macros.any((m) => m.id == parsed.id)) return false;
      if (_consumedRecordingIds.contains(parsed.id)) return false;

      final named = parsed.copyWith(name: _nextTakeName());
      _consumedRecordingIds.add(named.id);
      macros = [named, ...macros];
      activeMacroId = named.id;
      _persistSettings();
      unawaited(_repository.saveMacro(named));
      return true;
    } catch (_) {
      return false;
    }
  }

  String _nextTakeName() {
    final used = <int>{};
    for (final macro in macros) {
      final match = RegExp(r'^Take (\d+)$').firstMatch(macro.name);
      if (match != null) {
        final n = int.tryParse(match.group(1)!);
        if (n != null) used.add(n);
      }
    }
    var next = 1;
    while (used.contains(next)) {
      next++;
    }
    return 'Take $next';
  }

  /// Starts the transparent capture overlay and sends LoopTap to the background
  /// so the user can get to the app they want to record.
  Future<String?> startRecording() async {
    if (_launching) return null;
    if (!engineEnabled) {
      await _syncStatus();
    }
    if (!engineEnabled) {
      _notify();
      return 'Turn on LoopTap in Accessibility settings first.';
    }
    if (engineState != 'idle') {
      return 'A recording or playback is already running.';
    }

    _launching = true;
    _notify();
    try {
      final ok = await native.startRecording(manualStart: true);
      if (!ok) {
        await _syncStatus();
        return 'The gesture engine could not start recording. Please try again.';
      }
      // Optimistic local state closes the gap before the native event arrives
      // and prevents a double tap from starting two sessions. The engine now
      // waits on the READY pill until the user taps START.
      engineEnabled = true;
      engineState = 'countdown_record';
      engineMode = 'record';
      secondsLeft = 0;
      _notify();
      await Future<void>.delayed(const Duration(milliseconds: 240));
      await native.minimizeApp();
      return null;
    } finally {
      _launching = false;
      _notify();
    }
  }

  Future<String?> startPlayback() async {
    if (_launching) return null;
    final macro = activeMacro;
    if (macro == null) return 'Record a macro first.';
    if (!engineEnabled) {
      await _syncStatus();
    }
    if (!engineEnabled) {
      _notify();
      return 'Turn on LoopTap in Accessibility settings first.';
    }
    if (engineState != 'idle') {
      return 'A recording or playback is already running.';
    }

    _launching = true;
    _notify();
    try {
      final ok = await native.startPlayback(
        macroJson: jsonEncode(macro.toJson()),
        optionsJson: jsonEncode(playback.toNativeJson(manualStart: true)),
      );
      if (!ok) {
        await _syncStatus();
        return 'Playback could not start. Try re-recording the macro.';
      }
      engineEnabled = true;
      engineState = 'countdown_play';
      engineMode = 'play';
      loop = 0;
      loops = playback.loopMode == LoopMode.count ? playback.loopCount : -1;
      strokeCount = macro.strokes.length;
      secondsLeft = 0;
      _notify();
      await Future<void>.delayed(const Duration(milliseconds: 240));
      await native.minimizeApp();
      return null;
    } finally {
      _launching = false;
      _notify();
    }
  }

  Future<void> stopActive() async {
    if (engineMode == 'record' || engineState.contains('record')) {
      await native.stopRecording();
    } else {
      await native.stopPlayback();
    }
    await _syncStatus();
    await _recoverLastRecording();
    _notify();
  }

  void updatePlayback(PlaybackOptions next) {
    playback = next;
    _persistSettings();
    _notify();
  }

  Future<void> selectMacro(String id) async {
    if (!macros.any((m) => m.id == id)) return;
    activeMacroId = id;
    _persistSettings();
    _notify();
  }

  Future<void> renameMacro(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final index = macros.indexWhere((m) => m.id == id);
    if (index < 0) return;
    final updated = macros[index].copyWith(name: trimmed);
    final next = [...macros];
    next[index] = updated;
    macros = next;
    _notify();
    await _repository.saveMacro(updated);
  }

  Future<void> deleteMacro(String id) async {
    macros = macros.where((m) => m.id != id).toList(growable: false);
    if (activeMacroId == id) {
      activeMacroId = macros.isNotEmpty ? macros.first.id : null;
    }
    _persistSettings();
    _notify();
    await _repository.deleteMacro(id);
  }

  Future<void> openAccessibilitySettings() =>
      native.openAccessibilitySettings();

  Future<void> openAppDetails() => native.openAppDetails();

  void _persistSettings() {
    unawaited(
      _repository.saveSettings(
        StoredSettings(
          activeMacroId: activeMacroId,
          playback: playback,
          consumedRecordingIds: _consumedRecordingIds,
        ),
      ),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
