import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';

/// LoopTap's mark: two chasing arcs around a single tap point.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF9A63), AppColors.accent, Color(0xFFF04E22)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _BrandPainter()),
    );
  }
}

class _BrandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round;

    final radius = size.width * 0.255;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Two C-shaped arcs with little gaps give the mark its "loop" rhythm.
    canvas.drawArc(rect, -math.pi * 0.72, math.pi * 1.05, false, paint);
    canvas.drawArc(rect, math.pi * 0.28, math.pi * 1.05, false, paint);

    final dot = Paint()..color = AppColors.ink;
    canvas.drawCircle(center, size.width * 0.075, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LoopTapTopBar extends StatelessWidget {
  const LoopTapTopBar({
    super.key,
    required this.controller,
    required this.onEngineTap,
  });

  final AppController controller;
  final VoidCallback onEngineTap;

  @override
  Widget build(BuildContext context) {
    final on = controller.engineEnabled;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        children: [
          const BrandMark(),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'LoopTap',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                  height: 1.05,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'AUTO REPEATER',
                style: monoStyle.copyWith(
                  fontSize: 8.5,
                  letterSpacing: 1.7,
                  color: AppColors.faint,
                ),
              ),
            ],
          ),
          const Spacer(),
          _EnginePill(enabled: on, onTap: onEngineTap),
        ],
      ),
    );
  }
}

class _EnginePill extends StatelessWidget {
  const _EnginePill({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.mint : AppColors.faint;
    return Semantics(
      button: true,
      label: enabled
          ? 'Gesture engine on. Open engine settings'
          : 'Gesture engine off. Open accessibility settings',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.mint.withValues(alpha: 0.08)
                  : AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: enabled
                    ? AppColors.mint.withValues(alpha: 0.28)
                    : AppColors.line,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: enabled
                        ? [
                            BoxShadow(
                              color: AppColors.mint.withValues(alpha: 0.65),
                              blurRadius: 7,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  enabled ? 'ENGINE ON' : 'ENGINE OFF',
                  style: monoStyle.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: enabled ? AppColors.mint : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
