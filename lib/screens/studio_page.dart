import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/engine_onboarding.dart';
import '../widgets/macro_deck.dart';
import '../widgets/playback_rules.dart';

class StudioPage extends StatelessWidget {
  const StudioPage({
    super.key,
    required this.controller,
    required this.onRecord,
    required this.onPlay,
    required this.onStop,
    required this.onRename,
    this.scrollController,
  });

  final AppController controller;
  final VoidCallback onRecord;
  final VoidCallback onPlay;
  final VoidCallback onStop;
  final VoidCallback onRename;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const PageStorageKey('studio_scroll'),
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 132),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!controller.engineEnabled) ...[
            EngineOnboardingCard(
              onOpenSettings: controller.openAccessibilitySettings,
              onOpenAppDetails: controller.openAppDetails,
            ),
            const SizedBox(height: 28),
          ],
          const _Hero(),
          const SizedBox(height: 22),
          MacroDeckCard(
            controller: controller,
            onRecord: onRecord,
            onPlay: onPlay,
            onStop: onStop,
            onRename: onRename,
          ),
          const SizedBox(height: 18),
          PlaybackRulesCard(controller: controller),
          const SizedBox(height: 20),
          const _PrivacyNote(),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 20,
              height: 1.5,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'TAP  ·  HOLD  ·  SWIPE  ·  REPEAT',
                  style: monoStyle.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.25,
                    color: AppColors.accentBright,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontFamily: 'SpaceGrotesk',
              fontSize: 39,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.6,
              height: 1.02,
              color: AppColors.text,
            ),
            children: [
              TextSpan(text: 'Record once.\nReplay '),
              TextSpan(
                text: 'forever.',
                style: TextStyle(color: AppColors.accent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: const Text(
            'Teach LoopTap a tap, hold, or swipe in any app. It repeats the exact motion — as many times as you like.',
            style: TextStyle(
              fontSize: 14,
              height: 1.48,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          size: 13,
          color: AppColors.faint,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'No screen reading. No internet. Your gestures stay on this phone.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: AppColors.faint.withValues(alpha: 0.95),
            ),
          ),
        ),
      ],
    );
  }
}
