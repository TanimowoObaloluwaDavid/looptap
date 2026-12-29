import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../theme/app_theme.dart';
import 'macro_preview.dart';

class MacroLibraryCard extends StatelessWidget {
  const MacroLibraryCard({
    super.key,
    required this.macro,
    required this.active,
    required this.onSelect,
    required this.onRename,
    required this.onDelete,
  });

  final Macro macro;
  final bool active;
  final VoidCallback onSelect;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label:
          '${macro.name}, ${macro.actionSummary}, ${formatDuration(macro.durationMs)}${active ? ', on deck' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(11, 11, 8, 11),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF1A1D24) : AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: active
                  ? AppColors.accent.withValues(alpha: 0.52)
                  : AppColors.line,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.07),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 96,
                decoration: BoxDecoration(
                  color: const Color(0xFF0C0E12),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.lineSoft),
                ),
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.all(4),
                child: CustomPaint(
                  painter: MacroMapPainter(
                    macro: macro,
                    showFrame: true,
                    padding: 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${relativeDay(macro.createdAt).toUpperCase()} · ${formatClock(macro.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: monoStyle.copyWith(
                              fontSize: 8.5,
                              letterSpacing: 1.0,
                              color: AppColors.faint,
                            ),
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'ON DECK',
                              style: monoStyle.copyWith(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      macro.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        height: 1.2,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      macro.actionSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 13,
                          color: AppColors.faint,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formatDuration(macro.durationMs),
                          style: monoStyle.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 0.1,
                            color: AppColors.textSoft,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Container(width: 1, height: 10, color: AppColors.line),
                        const SizedBox(width: 9),
                        Text(
                          '${macro.screenWidth}×${macro.screenHeight}',
                          style: monoStyle.copyWith(
                            fontSize: 10,
                            letterSpacing: 0.1,
                            color: AppColors.faint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: PopupMenuButton<String>(
                      tooltip: 'Macro options',
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.muted,
                      ),
                      onSelected: (value) {
                        if (value == 'rename') onRename();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'rename',
                          height: 44,
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_rounded,
                                size: 17,
                                color: AppColors.muted,
                              ),
                              SizedBox(width: 10),
                              Text('Rename'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          height: 44,
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Delete',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: active ? AppColors.accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? AppColors.accent : AppColors.faint,
                        width: 1.4,
                      ),
                    ),
                    child: active
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.ink,
                          )
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
