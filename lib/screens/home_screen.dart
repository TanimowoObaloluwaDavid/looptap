import 'dart:async';

import 'package:flutter/material.dart';

import '../models/macro.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import 'guide_page.dart';
import 'library_page.dart';
import 'rename_dialog.dart';
import 'studio_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _tab = 0;
  final ScrollController _studioScroll = ScrollController();

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _studioScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(controller.onResume());
    }
  }

  void _setTab(int index) {
    if (_tab == index) return;
    setState(() => _tab = index);
  }

  void _goToStudio({bool toTop = false}) {
    setState(() => _tab = 0);
    if (toTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_studioScroll.hasClients) {
          _studioScroll.animateTo(
            0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: Duration(seconds: error ? 4 : 2),
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              size: 18,
              color: error ? AppColors.danger : AppColors.mint,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Engine + sessions
  // ---------------------------------------------------------------------------

  Future<void> _handleEngineTap() async {
    if (!controller.engineEnabled) {
      await controller.openAccessibilitySettings();
      return;
    }
    await _showEngineSheet();
  }

  Future<void> _showEngineSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const BrandMark(size: 36),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gesture engine is on',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.4,
                                color: AppColors.text,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'LoopTap can now record and replay touches.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1015),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.lineSoft),
                    ),
                    child: const Column(
                      children: [
                        _EngineFact(
                          icon: Icons.touch_app_outlined,
                          title: 'What it does',
                          detail: 'Draws the record / replay pill and dispatches the exact gestures you captured.',
                        ),
                        SizedBox(height: 12),
                        _EngineFact(
                          icon: Icons.visibility_off_outlined,
                          title: 'What it never does',
                          detail: 'Read screen content, collect text, or send anything over the internet.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            controller.openAccessibilitySettings();
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: const Text('Accessibility settings'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          controller.openAppDetails();
                        },
                        child: const Text('App info'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleRecord() async {
    final error = await controller.startRecording();
    if (!mounted || error == null) return;
    _showMessage(error, error: true);
  }

  Future<void> _handlePlay() async {
    final error = await controller.startPlayback();
    if (!mounted || error == null) return;
    _showMessage(error, error: true);
  }

  Future<void> _handleStop() async {
    final before = controller.macros.length;
    final wasRecording =
        controller.engineState == 'recording' ||
        controller.engineState == 'countdown_record';
    await controller.stopActive();
    if (!mounted) return;
    if (wasRecording && controller.macros.length > before) {
      final name = controller.activeMacro?.name ?? 'Your take';
      _showMessage('$name saved to your library. Ready to replay.');
    }
  }

  // ---------------------------------------------------------------------------
  // Library actions
  // ---------------------------------------------------------------------------

  Future<void> _selectMacro(Macro macro) async {
    await controller.selectMacro(macro.id);
    if (!mounted) return;
    _goToStudio(toTop: true);
    _showMessage('${macro.name} is now on the deck.');
  }

  Future<void> _renameMacro(Macro macro) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => RenameDialog(initialName: macro.name),
    );
    if (!mounted || result == null) return;
    await controller.renameMacro(macro.id, result);
    if (!mounted) return;
    _showMessage('Renamed to “$result”.');
  }

  Future<void> _deleteMacro(Macro macro) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete “${macro.name}”?'),
          content: const Text(
            'This removes the take and its recorded touches from this phone. You can’t undo it.',
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Keep it',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            FilledButton(
              key: const ValueKey('delete_confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return;
    await controller.deleteMacro(macro.id);
    if (!mounted) return;
    _showMessage('“${macro.name}” deleted.');
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final loading = controller.loading;
        return Scaffold(
          extendBody: true,
          backgroundColor: AppColors.bg,
          body: Stack(
            children: [
              const _AmbientGlow(),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    LoopTapTopBar(
                      controller: controller,
                      onEngineTap: _handleEngineTap,
                    ),
                    Expanded(
                      child: loading
                          ? const _LoadingView()
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                final slide =
                                    Tween<Offset>(
                                      begin: const Offset(0, 0.025),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    );
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: slide,
                                    child: child,
                                  ),
                                );
                              },
                              child: _tab == 0
                                  ? StudioPage(
                                      key: const ValueKey('studio_page'),
                                      controller: controller,
                                      scrollController: _studioScroll,
                                      onRecord: _handleRecord,
                                      onPlay: _handlePlay,
                                      onStop: _handleStop,
                                      onRename: () {
                                        final macro = controller.activeMacro;
                                        if (macro != null) _renameMacro(macro);
                                      },
                                    )
                                  : _tab == 1
                                  ? LibraryPage(
                                      key: const ValueKey('library_page'),
                                      controller: controller,
                                      onGoStudio: () =>
                                          _goToStudio(toTop: true),
                                      onSelect: _selectMacro,
                                      onRename: _renameMacro,
                                      onDelete: _deleteMacro,
                                    )
                                  : GuidePage(
                                      key: const ValueKey('guide_page'),
                                      controller: controller,
                                    ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: loading
              ? null
              : _BottomNav(
                  index: _tab,
                  macroCount: controller.macros.length,
                  onChanged: _setTab,
                ),
        );
      },
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -190,
            right: -150,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0.14),
                    AppColors.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -160,
            left: -170,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.mint.withValues(alpha: 0.055),
                    AppColors.mint.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.line),
            ),
            child: const Center(child: BrandMark(size: 42)),
          ),
          const SizedBox(height: 22),
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accent,
              backgroundColor: AppColors.line,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'WARMING UP THE DECK',
            style: monoStyle.copyWith(
              fontSize: 9.5,
              letterSpacing: 1.4,
              color: AppColors.faint,
            ),
          ),
        ],
      ),
    );
  }
}

class _EngineFact extends StatelessWidget {
  const _EngineFact({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.accentBright),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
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

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.index,
    required this.macroCount,
    required this.onChanged,
  });

  final int index;
  final int macroCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: 60,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: const Color(0xF216181D),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.42),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              _NavItem(
                label: 'Studio',
                icon: Icons.graphic_eq_rounded,
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              _NavItem(
                label: 'Library',
                icon: Icons.layers_outlined,
                selected: index == 1,
                badge: macroCount > 0 ? '$macroCount' : null,
                onTap: () => onChanged(1),
              ),
              _NavItem(
                label: 'Guide',
                icon: Icons.menu_book_outlined,
                selected: index == 2,
                onTap: () => onChanged(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.text : AppColors.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(19),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              height: double.infinity,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF262A33) : Colors.transparent,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.07)
                      : Colors.transparent,
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: selected ? AppColors.accent : AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: fg,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.surfaceHigher,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              badge!,
                              style: monoStyle.copyWith(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                color: selected
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
