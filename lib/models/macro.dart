import 'dart:math' as math;

enum LoopMode { count, timed, endless }

class MacroPoint {
  const MacroPoint({required this.x, required this.y, required this.t});

  final double x;
  final double y;
  final int t;

  factory MacroPoint.fromJson(Map<String, dynamic> json) => MacroPoint(
    x: (json['x'] as num).toDouble(),
    y: (json['y'] as num).toDouble(),
    t: (json['t'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 't': t};
}

class MacroStroke {
  const MacroStroke({
    required this.startMs,
    required this.durationMs,
    required this.points,
  });

  final int startMs;
  final int durationMs;
  final List<MacroPoint> points;

  int get endMs => startMs + durationMs;

  double get travel {
    if (points.length < 2) return 0;
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += math.sqrt(
        math.pow(points[i].x - points[i - 1].x, 2) +
            math.pow(points[i].y - points[i - 1].y, 2),
      );
    }
    return total;
  }

  /// Classifies what the finger did. Pixel thresholds are deliberately generous
  /// because macros can come from screens with very different densities.
  StrokeKind get kind {
    if (travel > 36) return StrokeKind.swipe;
    if (durationMs > 450) return StrokeKind.hold;
    return StrokeKind.tap;
  }

  factory MacroStroke.fromJson(Map<String, dynamic> json) {
    final rawPoints = (json['points'] as List<dynamic>? ?? const []);
    final points = rawPoints
        .map((p) => MacroPoint.fromJson(Map<String, dynamic>.from(p as Map)))
        .toList(growable: false);
    final start = (json['startMs'] as num?)?.toInt() ?? 0;
    final duration =
        (json['endMs'] as num?)?.toInt() ??
        (points.isEmpty ? 0 : points.last.t);
    return MacroStroke(
      startMs: math.max(0, start),
      durationMs: math.max(0, duration),
      points: points,
    );
  }

  Map<String, dynamic> toJson() => {
    'startMs': startMs,
    'endMs': durationMs,
    'points': points.map((p) => p.toJson()).toList(growable: false),
  };
}

enum StrokeKind { tap, hold, swipe }

class Macro {
  const Macro({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.durationMs,
    required this.screenWidth,
    required this.screenHeight,
    required this.strokes,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final int durationMs;
  final int screenWidth;
  final int screenHeight;
  final List<MacroStroke> strokes;

  int get tapCount => strokes.where((s) => s.kind == StrokeKind.tap).length;
  int get holdCount => strokes.where((s) => s.kind == StrokeKind.hold).length;
  int get swipeCount => strokes.where((s) => s.kind == StrokeKind.swipe).length;

  String get actionSummary {
    final parts = <String>[];
    if (tapCount > 0) parts.add('$tapCount tap${tapCount == 1 ? '' : 's'}');
    if (holdCount > 0) parts.add('$holdCount hold${holdCount == 1 ? '' : 's'}');
    if (swipeCount > 0) {
      parts.add('$swipeCount swipe${swipeCount == 1 ? '' : 's'}');
    }
    return parts.isEmpty ? 'No actions' : parts.join(' · ');
  }

  Macro copyWith({String? name}) => Macro(
    id: id,
    name: name ?? this.name,
    createdAt: createdAt,
    durationMs: durationMs,
    screenWidth: screenWidth,
    screenHeight: screenHeight,
    strokes: strokes,
  );

  factory Macro.fromJson(Map<String, dynamic> json) {
    final rawStrokes = (json['strokes'] as List<dynamic>? ?? const []);
    final strokes = rawStrokes
        .map((s) => MacroStroke.fromJson(Map<String, dynamic>.from(s as Map)))
        .toList(growable: false);
    final lastEnd = strokes.fold<int>(0, (m, s) => math.max(m, s.endMs));
    final rawDate = json['createdAt'] as String?;
    final created = rawDate == null
        ? DateTime.now()
        : (DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now());
    return Macro(
      id: json['id'] as String? ?? 'macro_${created.microsecondsSinceEpoch}',
      name: json['name'] as String? ?? 'Untitled take',
      createdAt: created,
      durationMs: math.max((json['durationMs'] as num?)?.toInt() ?? 0, lastEnd),
      screenWidth: (json['screenWidth'] as num?)?.toInt() ?? 1080,
      screenHeight: (json['screenHeight'] as num?)?.toInt() ?? 2400,
      strokes: strokes,
    );
  }

  /// Shape expected by the native accessibility engine. Extra fields (name,
  /// createdAt) are simply ignored on the Kotlin side.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'durationMs': durationMs,
    'screenWidth': screenWidth,
    'screenHeight': screenHeight,
    'strokes': strokes.map((s) => s.toJson()).toList(growable: false),
  };
}

class PlaybackOptions {
  const PlaybackOptions({
    this.loopMode = LoopMode.count,
    this.loopCount = 3,
    this.durationSeconds = 60,
    this.speed = 1.0,
    this.repeatDelayMs = 250,
  });

  static const List<double> speedPresets = [0.5, 1.0, 1.5, 2.0];
  static const List<int> durationPresets = [15, 30, 60, 300];
  static const List<int> delayPresets = [0, 250, 500, 1000];

  final LoopMode loopMode;
  final int loopCount;
  final int durationSeconds;
  final double speed;
  final int repeatDelayMs;

  String get speedLabel {
    if ((speed - speed.round().toDouble()).abs() < 0.001) {
      return '${speed.round()}×';
    }
    return '${speed.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}×';
  }

  String get loopSummary {
    switch (loopMode) {
      case LoopMode.count:
        final gap = repeatDelayMs == 0
            ? 'back-to-back'
            : '${formatSeconds(repeatDelayMs)} gap';
        return '$loopCount loop${loopCount == 1 ? '' : 's'} at $speedLabel, $gap between each.';
      case LoopMode.timed:
        return 'Runs for ${formatDuration(durationSeconds * 1000)} at $speedLabel, then stops on its own.';
      case LoopMode.endless:
        return 'Loops at $speedLabel until you tap STOP on the floating pill.';
    }
  }

  PlaybackOptions copyWith({
    LoopMode? loopMode,
    int? loopCount,
    int? durationSeconds,
    double? speed,
    int? repeatDelayMs,
  }) => PlaybackOptions(
    loopMode: loopMode ?? this.loopMode,
    loopCount: loopCount ?? this.loopCount,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    speed: speed ?? this.speed,
    repeatDelayMs: repeatDelayMs ?? this.repeatDelayMs,
  );

  /// Options accepted by AutoClickerService.startPlayback.
  ///
  /// With [manualStart] the native engine parks on a READY pill and only starts
  /// cycling when the user taps START; [countdownMs] is then ignored.
  Map<String, dynamic> toNativeJson({
    int countdownMs = 3000,
    bool manualStart = false,
  }) => {
    'mode': switch (loopMode) {
      LoopMode.count => 'count',
      LoopMode.timed => 'duration',
      LoopMode.endless => 'infinite',
    },
    'loopCount': loopCount,
    'durationMs': durationSeconds * 1000,
    'speed': speed,
    'repeatDelayMs': repeatDelayMs,
    'countdownMs': countdownMs,
    'manualStart': manualStart,
  };

  Map<String, dynamic> toStorageJson() => {
    'loopMode': loopMode.name,
    'loopCount': loopCount,
    'durationSeconds': durationSeconds,
    'speed': speed,
    'repeatDelayMs': repeatDelayMs,
  };

  factory PlaybackOptions.fromStorageJson(Map<String, dynamic> json) {
    final modeName = json['loopMode'] as String? ?? LoopMode.count.name;
    final mode = LoopMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => LoopMode.count,
    );
    final loadedSpeed = (json['speed'] as num?)?.toDouble() ?? 1.0;
    return PlaybackOptions(
      loopMode: mode,
      loopCount: ((json['loopCount'] as num?)?.toInt() ?? 3).clamp(1, 999),
      durationSeconds: ((json['durationSeconds'] as num?)?.toInt() ?? 60).clamp(
        5,
        86400,
      ),
      speed: PlaybackOptions.speedPresets.contains(loadedSpeed)
          ? loadedSpeed
          : 1.0,
      repeatDelayMs: ((json['repeatDelayMs'] as num?)?.toInt() ?? 250).clamp(
        0,
        60000,
      ),
    );
  }
}

String formatSeconds(int ms) {
  if (ms == 0) return '0s';
  if (ms % 1000 == 0) return '${ms ~/ 1000}s';
  return '${(ms / 1000).toStringAsFixed(1)}s';
}

String formatDuration(int ms) {
  if (ms < 1000) return '${ms}ms';
  final totalSeconds = ms / 1000.0;
  if (totalSeconds < 10) {
    final trimmed = totalSeconds
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');
    return '${trimmed}s';
  }
  final rounded = totalSeconds.round();
  if (rounded < 60) return '${rounded}s';
  final minutes = rounded ~/ 60;
  final seconds = rounded % 60;
  if (minutes < 60) {
    return seconds == 0 ? '${minutes}m' : '${minutes}m ${seconds}s';
  }
  final hours = minutes ~/ 60;
  final remMinutes = minutes % 60;
  return remMinutes == 0 ? '${hours}h' : '${hours}h ${remMinutes}m';
}

String formatClock(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String relativeDay(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 0) return 'Upcoming';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}
