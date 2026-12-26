import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../theme/app_theme.dart';

/// A literal mini-map of the recorded screen with every stroke drawn at its
/// real relative position. Used at full size on the deck and as a thumbnail in
/// the library.
class MacroPreview extends StatelessWidget {
  const MacroPreview({super.key, required this.macro, this.height = 188});

  final Macro macro;
  final double height;

  @override
  Widget build(BuildContext context) {
    final steps = macro.strokes.take(3).toList(growable: false);
    final remaining = macro.strokes.length - steps.length;
    final aspectLabel = '${macro.screenWidth}×${macro.screenHeight}';

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF0C0E12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          Positioned(
            top: -70,
            right: -50,
            child: IgnorePointer(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.10),
                      AppColors.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 86,
                  child: CustomPaint(
                    painter: MacroMapPainter(macro: macro, showFrame: true),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'MOTION MAP',
                            style: monoStyle.copyWith(
                              fontSize: 9,
                              letterSpacing: 1.2,
                              color: AppColors.faint,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            aspectLabel,
                            style: monoStyle.copyWith(
                              fontSize: 9,
                              letterSpacing: 0.3,
                              color: AppColors.faint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (var i = 0; i < steps.length; i++)
                              _StepRow(
                                index: i,
                                stroke: steps[i],
                                macro: macro,
                              ),
                            if (remaining > 0)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 28,
                                  top: 1,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '+ $remaining more',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.faint,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 7),
                      _TimelineStrip(macro: macro),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'START',
                            style: monoStyle.copyWith(
                              fontSize: 7.5,
                              letterSpacing: 1.0,
                              color: AppColors.faint,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'STOP · ${formatDuration(macro.durationMs)}',
                            style: monoStyle.copyWith(
                              fontSize: 7.5,
                              letterSpacing: 1.0,
                              color: AppColors.faint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.stroke,
    required this.macro,
  });

  final int index;
  final MacroStroke stroke;
  final Macro macro;

  @override
  Widget build(BuildContext context) {
    final p = stroke.points.isEmpty
        ? const MacroPoint(x: 0, y: 0, t: 0)
        : stroke.points.first;
    final xPct = macro.screenWidth == 0
        ? 0
        : ((p.x / macro.screenWidth) * 100).round();
    final yPct = macro.screenHeight == 0
        ? 0
        : ((p.y / macro.screenHeight) * 100).round();
    final kind = switch (stroke.kind) {
      StrokeKind.tap => 'Tap',
      StrokeKind.hold => 'Hold',
      StrokeKind.swipe => 'Swipe',
    };
    return Row(
      children: [
        Container(
          width: 21,
          height: 21,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.34)),
          ),
          child: Text(
            '${index + 1}'.padLeft(2, '0'),
            style: monoStyle.copyWith(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: AppColors.accentBright,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$kind  ·  +${formatSeconds(stroke.startMs)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'x $xPct%  ·  y $yPct%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: monoStyle.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.1,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineStrip extends StatelessWidget {
  const _TimelineStrip({required this.macro});

  final Macro macro;

  @override
  Widget build(BuildContext context) {
    final total = math.max(macro.durationMs, 1);
    return SizedBox(
      height: 6,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.lineSoft,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              for (var i = 0; i < macro.strokes.length; i++)
                Builder(
                  builder: (context) {
                    final s = macro.strokes[i];
                    final left = (s.startMs / total).clamp(0.0, 1.0) * width;
                    final rawWidth =
                        (math.max(24, s.durationMs) / total).clamp(0.0, 1.0) *
                        width;
                    final barWidth = math.max(4.0, rawWidth);
                    final safeLeft = math.min(
                      left,
                      math.max(0.0, width - barWidth),
                    );
                    return Positioned(
                      left: safeLeft,
                      top: 0,
                      bottom: 0,
                      width: math.min(barWidth, width),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: i == macro.strokes.length - 1
                              ? AppColors.mint
                              : AppColors.accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Draws just the phone-shaped motion map. With [showFrame] it draws a rounded
/// screen outline; without it, it fills the available box (for thumbnails).
class MacroMapPainter extends CustomPainter {
  MacroMapPainter({
    required this.macro,
    this.showFrame = true,
    this.padding = 3,
  });

  final Macro macro;
  final bool showFrame;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final sw = math.max(macro.screenWidth, 1).toDouble();
    final sh = math.max(macro.screenHeight, 1).toDouble();

    final availW = math.max(1.0, size.width - padding * 2);
    final availH = math.max(1.0, size.height - padding * 2);
    final scale = math.min(availW / sw, availH / sh);
    final viewW = sw * scale;
    final viewH = sh * scale;
    final left = (size.width - viewW) / 2;
    final top = (size.height - viewH) / 2;
    final rect = Rect.fromLTWH(left, top, viewW, viewH);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(showFrame ? 12 : 8),
    );

    canvas.save();
    canvas.clipRRect(rrect);
    if (showFrame) {
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFF11141A));
      // Soft spotlight in the middle of the screen.
      final spotlight = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.95,
          colors: [
            AppColors.accent.withValues(alpha: 0.11),
            AppColors.accent.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, spotlight);
    }

    Offset map(MacroPoint p) => Offset(
      left + (p.x / sw).clamp(0.0, 1.0) * viewW,
      top + (p.y / sh).clamp(0.0, 1.0) * viewH,
    );

    final density = math.max(0.72, math.min(1.15, viewW / 72));
    for (var i = 0; i < macro.strokes.length; i++) {
      final stroke = macro.strokes[i];
      if (stroke.points.isEmpty) continue;
      final progress = macro.strokes.length <= 1
          ? 1.0
          : i / (macro.strokes.length - 1);
      final color = Color.lerp(
        AppColors.accentBright,
        AppColors.accent,
        progress,
      )!;
      final points = stroke.points.map(map).toList(growable: false);

      if (stroke.kind == StrokeKind.swipe && points.length > 1) {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (var j = 1; j < points.length; j++) {
          path.lineTo(points[j].dx, points[j].dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.20)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7 * density
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4 * density
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawCircle(
          points.first,
          2.2 * density,
          Paint()..color = AppColors.text.withValues(alpha: 0.85),
        );
        canvas.drawCircle(
          points.last,
          2.8 * density,
          Paint()..color = AppColors.text,
        );
      } else {
        final at = points.first;
        final isHold = stroke.kind == StrokeKind.hold;
        // Halo
        canvas.drawCircle(
          at,
          (isHold ? 10.5 : 8.5) * density,
          Paint()..color = color.withValues(alpha: 0.16),
        );
        // Ring
        canvas.drawCircle(
          at,
          (isHold ? 6.6 : 5.2) * density,
          Paint()
            ..color = color.withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (isHold ? 1.8 : 1.4) * density,
        );
        // Core
        canvas.drawCircle(at, 2.7 * density, Paint()..color = color);
        if (isHold) {
          canvas.drawCircle(at, 1.1 * density, Paint()..color = AppColors.ink);
        }
      }
    }
    canvas.restore();

    if (showFrame) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = const Color(0xFF3A3F4B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      // Tiny notch to make the outline read as a phone.
      final notchW = math.min(22.0, viewW * 0.32);
      final notchH = math.max(2.5, 4.0 * density);
      final notch = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          rect.center.dx - notchW / 2,
          rect.top + 4,
          notchW,
          notchH,
        ),
        Radius.circular(notchH),
      );
      canvas.drawRRect(notch, Paint()..color = const Color(0xFF3A3F4B));
    }
  }

  @override
  bool shouldRepaint(covariant MacroMapPainter oldDelegate) =>
      oldDelegate.macro.id != macro.id ||
      oldDelegate.macro.strokes.length != macro.strokes.length ||
      oldDelegate.showFrame != showFrame ||
      oldDelegate.padding != padding;
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.055);
    const gap = 17.0;
    for (double y = gap / 2; y < size.height; y += gap) {
      for (double x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.85, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
