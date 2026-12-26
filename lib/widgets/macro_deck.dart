import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import 'macro_preview.dart';

class MacroDeckCard extends StatelessWidget {
  const MacroDeckCard({
    super.key,
    required this.controller,
    required this.onRecord,
    required this.onPlay,
    required this.onStop,
    required this.onRename,
  });

  final AppController controller;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final VoidCallback onStop;
  final VoidCallback onRename;

  @override
  Widget build(BuildContext context) {
    final macro = controller.activeMacro;
    final busy = controller.isBusy;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D2028), Color(0xFF14161B)],
        ),
        border: Border.all(color: const Color(0xFF303541)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DeckHeader(
            macro: macro,
            macroCount: controller.macros.length,
            onRename: macro == null ? null : onRename,
          ),
          const SizedBox(height: 14),
          if (macro == null) const _EmptyDeck() else MacroPreview(macro: macro),
          if (macro != null) ...[
            const SizedBox(height: 13),
            _MetricsRow(macro: macro, speed: controller.playback.speed),
          ],
          const SizedBox(height: 15),
          if (busy)
            _BusyArea(controller: controller, onStop: onStop)
          else
            Row(
              children: [
                Expanded(
                  child: DeckButton(
                    key: const ValueKey('record_button'),
                    label: macro == null ? 'Record' : 'Re-record',
                    icon: Icons.fiber_manual_record_rounded,
                    style: macro == null
                        ? DeckButtonStyle.accent
                        : DeckButtonStyle.secondary,
                    onTap: controller.canRecord ? onRecord : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DeckButton(
                    key: const ValueKey('play_button'),
                    label: 'Play macro',
                    icon: Icons.play_arrow_rounded,
                    style: DeckButtonStyle.mint,
                    onTap: controller.canPlay ? onPlay : null,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 11),
          _DeckHint(controller: controller, hasMacro: macro != null),
        ],
      ),
    );
  }
}

class _DeckHeader extends StatelessWidget {
  const _DeckHeader({
    required this.macro,
    required this.macroCount,
    required this.onRename,
  });

  final Macro? macro;
  final int macroCount;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'ACTIVE MACRO',
                    style: monoStyle.copyWith(
                      fontSize: 9.5,
                      letterSpacing: 1.4,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      macro?.name ?? 'Nothing on the deck',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                        height: 1.15,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  if (macro != null) ...[
                    const SizedBox(width: 2),
                    Semantics(
                      button: true,
                      label: 'Rename macro',
                      child: InkWell(
                        onTap: onRename,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 15,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.035),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: Text(
            macroCount == 0
                ? 'LIBRARY 00'
                : 'LIBRARY ${macroCount.toString().padLeft(2, '0')}',
            style: monoStyle.copyWith(
              fontSize: 9,
              letterSpacing: 0.8,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricsRow extends StatelessWidget {
  const _MetricsRow({required this.macro, required this.speed});

  final Macro macro;
  final double speed;

  @override
  Widget build(BuildContext context) {
    final perLoop = (macro.durationMs / speed).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _Metric(
                value: '${macro.strokes.length}',
                label: macro.strokes.length == 1 ? 'TOUCH' : 'TOUCHES',
              ),
            ),
            const _MetricDivider(),
            Expanded(
              child: _Metric(
                value: formatDuration(macro.durationMs),
                label: 'RECORDED',
              ),
            ),
            const _MetricDivider(),
            Expanded(
              child: _Metric(value: formatDuration(perLoop), label: 'PER LOOP'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            height: 1.1,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: monoStyle.copyWith(
            fontSize: 8.5,
            letterSpacing: 1.1,
            color: AppColors.faint,
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

class _BusyArea extends StatelessWidget {
  const _BusyArea({required this.controller, required this.onStop});

  final AppController controller;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final recording =
        controller.engineMode == 'record' ||
        controller.engineState.contains('record');
    final color = recording ? AppColors.accent : AppColors.mint;
    final String status;
    final String label;
    final IconData icon;

    switch (controller.engineState) {
      case 'countdown_record':
        status = controller.secondsLeft > 0
            ? 'Recording starts in ${math.max(1, controller.secondsLeft)}s — switch to your target app'
            : 'Ready to record — open your target app and tap START on the floating pill';
        label = 'Cancel recording';
        icon = Icons.close_rounded;
      case 'recording':
        status =
            'Recording · ${controller.strokeCount} touch${controller.strokeCount == 1 ? '' : 'es'} captured';
        label = 'Stop & save recording';
        icon = Icons.stop_rounded;
      case 'countdown_play':
        status = controller.secondsLeft > 0
            ? 'Playback starts in ${math.max(1, controller.secondsLeft)}s'
            : 'Ready to play — open your target app and tap START on the floating pill';
        label = 'Cancel playback';
        icon = Icons.close_rounded;
      case 'playing':
        final total = controller.loops > 0 ? '/${controller.loops}' : '';
        status =
            'Playing · loop ${math.max(1, controller.loop)}$total in the background';
        label = 'Stop playback';
        icon = Icons.stop_rounded;
      default:
        status = controller.launching
            ? 'Starting the gesture engine…'
            : 'A session is active';
        label = 'Stop session';
        icon = Icons.stop_rounded;
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.24)),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.6),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        DeckButton(
          key: const ValueKey('stop_button'),
          label: label,
          icon: icon,
          style: DeckButtonStyle.danger,
          onTap: onStop,
        ),
      ],
    );
  }
}

class _DeckHint extends StatelessWidget {
  const _DeckHint({required this.controller, required this.hasMacro});

  final AppController controller;
  final bool hasMacro;

  @override
  Widget build(BuildContext context) {
    final String message;
    if (controller.isBusy) {
      message =
          'Tap START on the floating pill when your target app is ready. Tap STOP there (or the button here) to finish; drag the grip if it covers something.';
    } else if (!hasMacro) {
      message =
          'Record leaves LoopTap and waits. Open your target app, tap START on the pill, then every tap you make is captured.';
    } else {
      message =
          'Play waits on a READY pill. Open the target app, tap START, and it repeats this motion on screen.';
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: AppColors.faint,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

enum DeckButtonStyle { accent, mint, secondary, danger }

class DeckButton extends StatefulWidget {
  const DeckButton({
    super.key,
    required this.label,
    required this.icon,
    required this.style,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final DeckButtonStyle style;
  final VoidCallback? onTap;

  @override
  State<DeckButton> createState() => _DeckButtonState();
}

class _DeckButtonState extends State<DeckButton> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color? border;
    late final List<BoxShadow> shadows;

    if (!_enabled) {
      bg = AppColors.surfaceHigh;
      fg = AppColors.faint;
      border = AppColors.lineSoft;
      shadows = const [];
    } else {
      switch (widget.style) {
        case DeckButtonStyle.accent:
          bg = AppColors.accent;
          fg = AppColors.ink;
          border = null;
          shadows = [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.24),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ];
        case DeckButtonStyle.mint:
          bg = AppColors.mint;
          fg = AppColors.ink;
          border = null;
          shadows = [
            BoxShadow(
              color: AppColors.mint.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ];
        case DeckButtonStyle.secondary:
          bg = AppColors.surfaceHigher;
          fg = AppColors.text;
          border = AppColors.line;
          shadows = const [];
        case DeckButtonStyle.danger:
          bg = AppColors.danger.withValues(alpha: 0.12);
          fg = const Color(0xFFFF8E8E);
          border = AppColors.danger.withValues(alpha: 0.42);
          shadows = const [];
      }
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 54,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(17),
              border: border == null ? null : Border.all(color: border),
              boxShadow: shadows,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 19, color: fg),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: fg,
                    ),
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

class _EmptyDeck extends StatefulWidget {
  const _EmptyDeck();

  @override
  State<_EmptyDeck> createState() => _EmptyDeckState();
}

class _EmptyDeckState extends State<_EmptyDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 188,
      decoration: BoxDecoration(
        color: const Color(0xFF0C0E12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: _EmptyDeckPainter(progress: _controller.value),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Your stage is empty',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: AppColors.text.withValues(alpha: 0.94),
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Record a few taps and they will appear here.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDeckPainter extends CustomPainter {
  const _EmptyDeckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.055);
    const gap = 17.0;
    for (double y = gap / 2; y < size.height; y += gap) {
      for (double x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.85, dotPaint);
      }
    }

    final center = Offset(size.width / 2, 66);

    for (var i = 0; i < 2; i++) {
      final t = (progress + i * 0.5) % 1.0;
      final radius = 16 + t * 44;
      final alpha = (1 - t) * 0.38;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.accent.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    canvas.drawCircle(
      center,
      15,
      Paint()..color = AppColors.accent.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      center,
      15,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(center, 4.2, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(covariant _EmptyDeckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
