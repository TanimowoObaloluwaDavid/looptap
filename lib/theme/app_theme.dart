import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppColors {
  static const Color bg = Color(0xFF0B0C0F);
  static const Color bgLift = Color(0xFF101217);
  static const Color surface = Color(0xFF14161B);
  static const Color surfaceHigh = Color(0xFF1B1E25);
  static const Color surfaceHigher = Color(0xFF222630);
  static const Color line = Color(0xFF282C36);
  static const Color lineSoft = Color(0xFF1F232B);

  static const Color text = Color(0xFFF5F1E8);
  static const Color textSoft = Color(0xFFD0CEC8);
  static const Color muted = Color(0xFF989DA9);
  static const Color faint = Color(0xFF636977);

  static const Color accent = Color(0xFFFF6B3D);
  static const Color accentBright = Color(0xFFFF9A6C);
  static const Color accentDim = Color(0xFFFFB596);
  static const Color mint = Color(0xFF9EE7C0);
  static const Color mintDim = Color(0xFF6FB895);
  static const Color danger = Color(0xFFFF4D4D);
  static const Color ink = Color(0xFF15171C);
}

const TextStyle monoStyle = TextStyle(
  fontFamily: 'JetBrainsMono',
  fontWeight: FontWeight.w500,
  letterSpacing: 0.6,
  height: 1.25,
);

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'SpaceGrotesk',
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.ink,
      secondary: AppColors.mint,
      onSecondary: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
      onError: Colors.white,
      outline: AppColors.line,
    ),
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          fontFamily: 'SpaceGrotesk',
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        )
        .copyWith(
          bodyLarge: const TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 15,
            height: 1.45,
            color: AppColors.text,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 14,
            height: 1.45,
            color: AppColors.text,
          ),
          bodySmall: const TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 12.5,
            height: 1.4,
            color: AppColors.muted,
          ),
        ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.accent,
      selectionColor: Color(0x55FF6B3D),
      selectionHandleColor: AppColors.accent,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigher,
      contentTextStyle: const TextStyle(
        fontFamily: 'SpaceGrotesk',
        color: AppColors.text,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.line),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: AppColors.text,
      ),
      contentTextStyle: const TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 14,
        height: 1.45,
        color: AppColors.muted,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.lineSoft,
      thickness: 1,
      space: 1,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surfaceHigher,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      textStyle: const TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.text,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.surfaceHigher,
        disabledForegroundColor: AppColors.faint,
        textStyle: const TextStyle(
          fontFamily: 'SpaceGrotesk',
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.text,
        textStyle: const TextStyle(
          fontFamily: 'SpaceGrotesk',
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

SystemUiOverlayStyle get appSystemUiStyle => const SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);
