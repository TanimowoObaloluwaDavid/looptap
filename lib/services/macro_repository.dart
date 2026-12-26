import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/macro.dart';

class StoredSettings {
  const StoredSettings({
    this.activeMacroId,
    this.playback = const PlaybackOptions(),
    this.consumedRecordingIds = const <String>{},
  });

  final String? activeMacroId;
  final PlaybackOptions playback;

  /// Native recordings are kept in memory by the accessibility service until
  /// Flutter consumes them. Remembering consumed ids prevents a deleted macro
  /// from being re-imported when the app resumes.
  final Set<String> consumedRecordingIds;

  factory StoredSettings.fromJson(Map<String, dynamic> json) {
    final rawIds = json['consumedRecordingIds'] as List<dynamic>? ?? const [];
    return StoredSettings(
      activeMacroId: json['activeMacroId'] as String?,
      playback: PlaybackOptions.fromStorageJson(
        Map<String, dynamic>.from(json['playback'] as Map? ?? const {}),
      ),
      consumedRecordingIds: rawIds.map((e) => e.toString()).toSet(),
    );
  }

  Map<String, dynamic> toJson() => {
    'activeMacroId': activeMacroId,
    'playback': playback.toStorageJson(),
    'consumedRecordingIds': consumedRecordingIds.toList(growable: false),
  };
}

/// JSON-file storage for macros and playback preferences. Everything stays on
/// the device in the app's private documents directory.
class MacroRepository {
  Directory? _root;

  Future<Directory> _rootDir() async {
    final existing = _root;
    if (existing != null) return existing;
    final documents = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(documents.path, 'looptap'));
    final macros = Directory(p.join(root.path, 'macros'));
    if (!await macros.exists()) {
      await macros.create(recursive: true);
    }
    _root = root;
    return root;
  }

  Future<Directory> _macrosDir() async {
    final root = await _rootDir();
    final dir = Directory(p.join(root.path, 'macros'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  File _macroFile(Directory dir, String id) {
    final safe = id.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    return File(p.join(dir.path, '$safe.json'));
  }

  Future<List<Macro>> loadMacros() async {
    final dir = await _macrosDir();
    final macros = <Macro>[];
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.json')) continue;
        try {
          final raw = jsonDecode(await entity.readAsString());
          final macro = Macro.fromJson(Map<String, dynamic>.from(raw as Map));
          if (macro.strokes.isEmpty || macro.id.isEmpty) continue;
          macros.add(macro);
        } catch (_) {
          // A corrupt file should never take down the whole library.
        }
      }
    } catch (_) {
      // Storage unavailable: treat as an empty library.
    }
    macros.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return macros;
  }

  Future<void> saveMacro(Macro macro) async {
    final dir = await _macrosDir();
    final file = _macroFile(dir, macro.id);
    await file.writeAsString(jsonEncode(macro.toJson()), flush: true);
  }

  Future<void> deleteMacro(String id) async {
    final dir = await _macrosDir();
    final file = _macroFile(dir, id);
    if (await file.exists()) await file.delete();
  }

  Future<StoredSettings> loadSettings() async {
    try {
      final root = await _rootDir();
      final file = File(p.join(root.path, 'settings.json'));
      if (!await file.exists()) return const StoredSettings();
      final raw = jsonDecode(await file.readAsString());
      return StoredSettings.fromJson(Map<String, dynamic>.from(raw as Map));
    } catch (_) {
      return const StoredSettings();
    }
  }

  Future<void> saveSettings(StoredSettings settings) async {
    try {
      final root = await _rootDir();
      final file = File(p.join(root.path, 'settings.json'));
      await file.writeAsString(jsonEncode(settings.toJson()), flush: true);
    } catch (_) {
      // Preferences are best-effort; the in-memory state still works.
    }
  }
}
