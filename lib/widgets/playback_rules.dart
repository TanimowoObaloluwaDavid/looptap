import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';

class PlaybackRulesCard extends StatelessWidget {
  const PlaybackRulesCard({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final options = controller.playback;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PLAYBACK RULES',
                      style: monoStyle.copyWith(
                        fontSize: 9.5,
                        letterSpacing: 1.4,
                        color: AppColors.accentBright,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Make it repeat your way.',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.6,
                        height: 1.15,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 19,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _Segmented<LoopMode>(
            value: options.loopMode,
            items: const [
              _SegmentItem(
                value: LoopMode.count,
                label: 'Count',
                icon: Icons.repeat_rounded,
              ),
              _SegmentItem(
                value: LoopMode.timed,
                label: 'Timed',
                icon: Icons.timer_outlined,
              ),
              _SegmentItem(
                value: LoopMode.endless,
                label: 'Endless',
                icon: Icons.all_inclusive_rounded,
              ),
            ],
            onChanged: (mode) =>
                controller.updatePlayback(options.copyWith(loopMode: mode)),
          ),
          const SizedBox(height: 16),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: KeyedSubtree(
              key: ValueKey(options.loopMode),
              child: _ModeBody(
                options: options,
                onChanged: controller.updatePlayback,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          _FieldHeader(
            label: 'Speed',
            hint: 'Scales the whole motion',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                options.speedLabel,
                style: monoStyle.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: AppColors.accentBright,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final speed in PlaybackOptions.speedPresets)
                ChoicePill(
                  key: ValueKey('speed_$speed'),
                  label: speed == 1.0
                      ? '1×'
                      : '${speed.toString().replaceFirst(RegExp(r'\.0$'), '')}×',
                  selected: (options.speed - speed).abs() < 0.001,
                  onTap: () =>
                      controller.updatePlayback(options.copyWith(speed: speed)),
                ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: options.loopMode == LoopMode.timed
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldHeader(
                          label: 'Gap between loops',
                          hint: 'A short breather after each cycle',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final ms in PlaybackOptions.delayPresets)
                              ChoicePill(
                                key: ValueKey('gap_$ms'),
                                label: ms == 0
                                    ? 'None'
                                    : ms < 1000
                                    ? '${(ms / 1000).toStringAsFixed(ms == 250 ? 2 : 1)}s'
                                    : '1s',
                                selected: options.repeatDelayMs == ms,
                                onTap: () => controller.updatePlayback(
                                  options.copyWith(repeatDelayMs: ms),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0F13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.lineSoft),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.autorenew_rounded,
                    size: 16,
                    color: AppColors.mint,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    options.loopSummary,
                    key: const ValueKey('loop_summary'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.42,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSoft,
                    ),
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

class _ModeBody extends StatelessWidget {
  const _ModeBody({required this.options, required this.onChanged});

  final PlaybackOptions options;
  final ValueChanged<PlaybackOptions> onChanged;

  @override
  Widget build(BuildContext context) {
    switch (options.loopMode) {
      case LoopMode.count:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldHeader(
              label: 'Number of loops',
              hint: 'Stop by itself after this many cycles',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _StepperButton(
                  key: const ValueKey('loop_minus'),
                  icon: Icons.remove_rounded,
                  semanticLabel: 'Decrease loops',
                  onTap: options.loopCount > 1
                      ? () => onChanged(
                          options.copyWith(loopCount: options.loopCount - 1),
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${options.loopCount}',
                        key: const ValueKey('loop_count'),
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.6,
                          height: 1.0,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        options.loopCount == 1 ? 'LOOP' : 'LOOPS',
                        style: monoStyle.copyWith(
                          fontSize: 8.5,
                          letterSpacing: 1.2,
                          color: AppColors.faint,
                        ),
                      ),
                    ],
                  ),
                ),
                _StepperButton(
                  key: const ValueKey('loop_plus'),
                  icon: Icons.add_rounded,
                  semanticLabel: 'Increase loops',
                  onTap: options.loopCount < 999
                      ? () => onChanged(
                          options.copyWith(loopCount: options.loopCount + 1),
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final preset in const [1, 5, 10, 25]) ...[
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: preset == 25 ? 0 : 7),
                      child: ChoicePill(
                        label: '$preset',
                        selected: options.loopCount == preset,
                        onTap: () =>
                            onChanged(options.copyWith(loopCount: preset)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      case LoopMode.timed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FieldHeader(
              label: 'Time limit',
              hint: 'Timer starts when playback begins',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final seconds in PlaybackOptions.durationPresets)
                  ChoicePill(
                    key: ValueKey('duration_$seconds'),
                    label: seconds < 60 ? '${seconds}s' : '${seconds ~/ 60}m',
                    selected: options.durationSeconds == seconds,
                    onTap: () =>
                        onChanged(options.copyWith(durationSeconds: seconds)),
                  ),
              ],
            ),
          ],
        );
      case LoopMode.endless:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.065),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.all_inclusive_rounded,
                size: 18,
                color: AppColors.accentBright,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'No finish line. It keeps looping until you tap STOP on the floating pill.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.42,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSoft,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _FieldHeader extends StatelessWidget {
  const _FieldHeader({required this.label, required this.hint, this.trailing});

  final String label;
  final String hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.muted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        color: enabled ? AppColors.surfaceHigh : AppColors.surface,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled ? AppColors.line : AppColors.lineSoft,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(
              icon,
              size: 21,
              color: enabled ? AppColors.text : AppColors.faint,
            ),
          ),
        ),
      ),
    );
  }
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            height: 38,
            padding: EdgeInsets.symmetric(horizontal: expand ? 4 : 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.15)
                  : const Color(0xFF0E1015),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColors.accent.withValues(alpha: 0.65)
                    : AppColors.line,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.accentBright : AppColors.muted,
              ),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

class _SegmentItem<T> {
  const _SegmentItem({
    required this.value,
    required this.label,
    required this.icon,
  });

  final T value;
  final String label;
  final IconData icon;
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<_SegmentItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F13),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.lineSoft),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Semantics(
                button: true,
                selected: item.value == value,
                label: '${item.label} loops',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(item.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    height: 40,
                    decoration: BoxDecoration(
                      color: item.value == value
                          ? AppColors.accent
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: item.value == value
                          ? [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.22),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 15,
                          color: item.value == value
                              ? AppColors.ink
                              : AppColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: item.value == value
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
