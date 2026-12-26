import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/library_card.dart';
import '../widgets/macro_deck.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.controller,
    required this.onGoStudio,
    required this.onSelect,
    required this.onRename,
    required this.onDelete,
  });

  final AppController controller;
  final VoidCallback onGoStudio;
  final ValueChanged<Macro> onSelect;
  final ValueChanged<Macro> onRename;
  final ValueChanged<Macro> onDelete;

  @override
  Widget build(BuildContext context) {
    final macros = controller.macros;
    return SingleChildScrollView(
      key: const PageStorageKey('library_scroll'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 132),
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
                      'LIBRARY',
                      style: monoStyle.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                        color: AppColors.accentBright,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your saved takes.',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -1.2,
                        height: 1.08,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  '${macros.length.toString().padLeft(2, '0')} TAKES',
                  style: monoStyle.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              'Every recording is stored only on this phone. Pick one for the deck, rename it, or clear it out.',
              style: TextStyle(
                fontSize: 14,
                height: 1.48,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (macros.isEmpty)
            _EmptyLibrary(onGoStudio: onGoStudio)
          else ...[
            for (final macro in macros) ...[
              MacroLibraryCard(
                key: ValueKey('macro_card_${macro.id}'),
                macro: macro,
                active: macro.id == controller.activeMacroId,
                onSelect: () => onSelect(macro),
                onRename: () => onRename(macro),
                onDelete: () => onDelete(macro),
              ),
              const SizedBox(height: 11),
            ],
            const SizedBox(height: 7),
            DeckButton(
              label: 'Record a new take',
              icon: Icons.add_rounded,
              style: DeckButtonStyle.secondary,
              onTap: onGoStudio,
            ),
          ],
          const SizedBox(height: 20),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.sd_storage_outlined,
                  size: 13,
                  color: AppColors.faint,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Private on-device storage · ${macros.length} of ${macros.length} take${macros.length == 1 ? '' : 's'} shown',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.faint,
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

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onGoStudio});

  final VoidCallback onGoStudio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B1E25), AppColors.surface],
        ),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.25),
              ),
            ),
            child: const Icon(
              Icons.layers_outlined,
              size: 30,
              color: AppColors.accentBright,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Nothing saved yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              'Record your first take in the Studio. Once you stop, it lands here automatically - ready to replay any time.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.48,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 190,
            child: DeckButton(
              label: 'Open Studio',
              icon: Icons.auto_awesome_rounded,
              style: DeckButtonStyle.accent,
              onTap: onGoStudio,
            ),
          ),
        ],
      ),
    );
  }
}
