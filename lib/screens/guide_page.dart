import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';

class GuidePage extends StatelessWidget {
  const GuidePage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const PageStorageKey('guide_scroll'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 132),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIELD GUIDE',
            style: monoStyle.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              color: AppColors.accentBright,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Teach it once.\nLet it run.',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.2,
              height: 1.08,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              'LoopTap turns real touches into a repeatable macro. Here is the whole routine.',
              style: TextStyle(
                fontSize: 14,
                height: 1.48,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const _GuideStep(
            number: '01',
            title: 'Record',
            icon: Icons.fiber_manual_record_rounded,
            color: AppColors.accent,
            body: 'Tap Record in Studio. LoopTap slips into the background and parks a READY pill. Open the app underneath, tap START on the pill, and every tap, hold, or swipe is captured and passed straight through so you can keep using the app normally.',
          ),
          const SizedBox(height: 11),
          const _GuideStep(
            number: '02',
            title: 'Play',
            icon: Icons.play_arrow_rounded,
            color: AppColors.mint,
            body: 'Tap Play and switch to the app you want to control. Open the right screen, then tap START on the READY pill. LoopTap replays your touches at the exact same screen positions and timing, repeating them by your loop rules.',
          ),
          const SizedBox(height: 11),
          const _GuideStep(
            number: '03',
            title: 'Stop or steer',
            icon: Icons.stop_rounded,
            color: AppColors.accentBright,
            body: 'The floating pill has its own START and STOP buttons. Tap START when you are ready, and STOP whenever you want. After playback stops, the pill returns to READY with the same take loaded so you can replay without reopening LoopTap. Drag it by the grip if it covers something, or tap ✕ to close it. Count and Timed modes stop by themselves; Endless keeps going until you tap STOP.',
          ),
          const SizedBox(height: 22),
          const _GuideSectionTitle(
            eyebrow: 'WHAT GOES INTO A MACRO',
            title: 'Captured, to the pixel.',
          ),
          const SizedBox(height: 12),
          const _CapturedCard(),
          const SizedBox(height: 22),
          const _GuideSectionTitle(
            eyebrow: 'CLEAN LOOP CHECKLIST',
            title: 'Small habits, tight loops.',
          ),
          const SizedBox(height: 12),
          const _ChecklistCard(),
          const SizedBox(height: 22),
          _TrustCard(onOpenSettings: controller.openAccessibilitySettings),
          const SizedBox(height: 22),
          Center(
            child: Text(
              'LOOPTAP 1.1.0  ·  MADE FOR ANDROID',
              style: monoStyle.copyWith(
                fontSize: 8.5,
                letterSpacing: 1.2,
                color: AppColors.faint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({
    required this.number,
    required this.title,
    required this.icon,
    required this.color,
    required this.body,
  });

  final String number;
  final String title;
  final IconData icon;
  final Color color;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.28)),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                number,
                style: monoStyle.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.faint,
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    height: 1.15,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.muted,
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

class _GuideSectionTitle extends StatelessWidget {
  const _GuideSectionTitle({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: monoStyle.copyWith(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.3,
            color: AppColors.faint,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.7,
            height: 1.15,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}

class _CapturedCard extends StatelessWidget {
  const _CapturedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _Tag(label: 'Taps', icon: Icons.touch_app_rounded, good: true),
              _Tag(
                label: 'Long-presses',
                icon: Icons.pan_tool_alt_outlined,
                good: true,
              ),
              _Tag(
                label: 'Swipes & paths',
                icon: Icons.gesture_rounded,
                good: true,
              ),
              _Tag(
                label: 'Pauses & timing',
                icon: Icons.timelapse_rounded,
                good: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 13),
          Text(
            'LEFT OUT ON PURPOSE',
            style: monoStyle.copyWith(
              fontSize: 8.5,
              letterSpacing: 1.2,
              color: AppColors.faint,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _Tag(label: 'Multi-finger pinches', good: false),
              _Tag(label: 'Keyboard input', good: false),
              _Tag(label: 'Text & screen content', good: false),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.icon, required this.good});

  final String label;
  final IconData? icon;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final color = good ? AppColors.textSoft : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: good
            ? AppColors.accent.withValues(alpha: 0.085)
            : const Color(0xFF101217),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: good
              ? AppColors.accent.withValues(alpha: 0.24)
              : AppColors.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon ?? Icons.remove_rounded,
            size: 14,
            color: good ? AppColors.accentBright : AppColors.faint,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: const Column(
        children: [
          _CheckItem(
            text: 'Leave a beat between taps. Each touch is echoed to the app with a tiny handoff, so very fast double-taps can lose the second tap while recording.',
          ),
          _CheckItem(
            text: 'Keep the same orientation. Macros replay at exact screen coordinates, so rotating the phone moves the targets.',
          ),
          _CheckItem(
            text: 'Start playback with the target app already open. Pressing Play drops LoopTap to the background and parks a READY pill, so you can get into position first and then tap START.',
          ),
          _CheckItem(
            text: 'Don’t tap the moving pill. Drag it by the dotted grip into a quiet corner before you press Play.',
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  const _CheckItem({required this.text, this.isLast = false});

  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 8 : 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 19,
            height: 19,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.mint.withValues(alpha: 0.32)),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 12,
              color: AppColors.mint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.48,
                color: AppColors.textSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustCard extends StatelessWidget {
  const _TrustCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.mint.withValues(alpha: 0.10), AppColors.surface],
        ),
        border: Border.all(color: AppColors.mint.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: AppColors.mint,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Private by design',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const Text(
            'LoopTap has no internet permission. Its accessibility service is configured without window-content access, so it can’t read what’s on your screen. The switch is used for one job only: sending the gestures you recorded.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSoft,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                foregroundColor: AppColors.mint,
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 15),
              label: const Text('Open Android accessibility settings'),
            ),
          ),
        ],
      ),
    );
  }
}
