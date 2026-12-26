import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class EngineOnboardingCard extends StatelessWidget {
  const EngineOnboardingCard({
    super.key,
    required this.onOpenSettings,
    required this.onOpenAppDetails,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAppDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1B17), Color(0xFF18181D)],
        ),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.30)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.07),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.touch_app_rounded,
                  size: 22,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ONE SWITCH TO START',
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                        color: AppColors.accentBright,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Wake the gesture engine',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                        height: 1.15,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Android needs one accessibility switch before LoopTap can tap on your behalf. '
            'LoopTap never reads your screen, keystrokes, or personal data.',
            style: TextStyle(
              fontSize: 13,
              height: 1.48,
              color: AppColors.textSoft,
            ),
          ),
          const SizedBox(height: 15),
          const _Step(number: '1', text: 'Tap “Open settings” below.'),
          const _Step(
            number: '2',
            text: 'Find LoopTap under Installed apps or Downloaded services.',
          ),
          const _Step(
            number: '3',
            text: 'Turn LoopTap on, then accept Android’s permission prompt.',
            isLast: true,
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('open_accessibility_settings'),
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const Text('Open settings'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                key: const ValueKey('open_app_info'),
                onPressed: onOpenAppDetails,
                icon: const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.muted,
                ),
                label: const Text('App info'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 14,
                  color: AppColors.faint,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Switch greyed out on Android 13+? Open App info → ⋮ → Allow restricted settings, then try again.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.42,
                    color: AppColors.muted.withValues(alpha: 0.95),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text, this.isLast = false});

  final String number;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.055),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
            ),
            child: Text(
              number,
              style: monoStyle.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
                color: AppColors.accentBright,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
