import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF000000);
  static const surface = Color(0xFF0E0E10);
  static const card = Color(0xFF1A1A1C);
  static const cardHi = Color(0xFF262629);
  static const border = Color(0xFF2A2A2D);
  static const lime = Color(0xFFC6F100);
  static const text = Color(0xFFF2F2F7);
  static const muted = Color(0xFF8E8E93);
  static const danger = Color(0xFFFF5C5C);
  static const warn = Color(0xFFFFB84D);
  static const info = Color(0xFF4DA8FF);
  static const protein = Color(0xFFFF7A59);
  static const carbs = Color(0xFF4DA8FF);
  static const fat = Color(0xFFFFD166);
  static const water = Color(0xFF4DD0E1);
}

extension ColorX on Color {
  /// Same colour with the given opacity (0..1).
  Color o(double opacity) => withAlpha((opacity * 255).round());
}

/// Type scale. One family (Inter, the closest match to Apple's SF) with tight tracking and semibold weights.
class AppText {
  /// Big page title.
  static TextStyle get h1 => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        height: 1.2,
        color: AppColors.text,
      );

  /// Section / card title.
  static TextStyle get h2 => GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.25,
        color: AppColors.text,
      );

  /// Small title (list items, section headers).
  static TextStyle get h3 => GoogleFonts.inter(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        height: 1.3,
        color: AppColors.text,
      );

  /// Numbers and key figures.
  static TextStyle get number => GoogleFonts.inter(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: AppColors.text,
      );

  /// Small uppercase label above a title.
  static TextStyle get eyebrow => GoogleFonts.inter(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: AppColors.muted,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontSize: 13,
        height: 1.4,
        color: AppColors.text,
      );

  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 11.5,
        height: 1.35,
        color: AppColors.muted,
      );
}

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final inter = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );
    final text = inter.copyWith(
      displayLarge: GoogleFonts.inter(textStyle: inter.displayLarge, fontWeight: FontWeight.w700),
      displayMedium: GoogleFonts.inter(textStyle: inter.displayMedium, fontWeight: FontWeight.w700),
      displaySmall: GoogleFonts.inter(textStyle: inter.displaySmall, fontWeight: FontWeight.w700),
      headlineLarge: GoogleFonts.inter(textStyle: inter.headlineLarge, fontWeight: FontWeight.w700),
      headlineMedium: GoogleFonts.inter(textStyle: inter.headlineMedium, fontWeight: FontWeight.w700),
      headlineSmall: GoogleFonts.inter(textStyle: inter.headlineSmall, fontWeight: FontWeight.w700),
      titleLarge: GoogleFonts.inter(textStyle: inter.titleLarge, fontWeight: FontWeight.w700),
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.lime,
        onPrimary: AppColors.bg,
        secondary: AppColors.lime,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        error: AppColors.danger,
      ),
      textTheme: text,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: AppColors.text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1C1C1E),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border.o(0.7)),
        focusedBorder: border(AppColors.lime, 1.5),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.5),
        hintStyle: GoogleFonts.inter(color: AppColors.muted, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: AppColors.muted, fontSize: 14),
        floatingLabelStyle: GoogleFonts.inter(color: AppColors.lime, fontSize: 13),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.lime,
        selectionHandleColor: AppColors.lime,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lime,
          foregroundColor: AppColors.bg,
          disabledBackgroundColor: AppColors.border,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.border),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.lime,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.text),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: Colors.transparent,
        height: 62,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? AppColors.lime : AppColors.muted,
            )),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              size: 25,
              color: s.contains(WidgetState.selected) ? AppColors.lime : AppColors.muted,
            )),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.lime.o(0.18),
        side: const BorderSide(color: AppColors.border),
        labelStyle: GoogleFonts.inter(
            color: AppColors.text, fontWeight: FontWeight.w500, fontSize: 13),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: GoogleFonts.inter(
            fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.muted),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.lime : Colors.transparent),
        checkColor: WidgetStateProperty.all(AppColors.bg),
        side: const BorderSide(color: AppColors.muted, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.bg : AppColors.muted),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.lime : AppColors.card),
        trackOutlineColor: WidgetStateProperty.all(AppColors.border),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.cardHi,
        contentTextStyle: GoogleFonts.inter(color: AppColors.text, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.lime),
    );
  }
}
