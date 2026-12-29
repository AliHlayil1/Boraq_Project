import 'package:material_ui/material_ui.dart';

/// Colour tokens from the Boraq design system.
abstract final class BoraqColors {
  static const primary = Color(0xFF173B63);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFEBF1FF);
  static const secondary = Color(0xFF2878C7);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFEAF1FF);
  static const onSecondaryContainer = Color(0xFF004881);
  static const accent = Color(0xFF19A7A0);
  static const onAccent = Color(0xFF00201E);
  static const accentContainer = Color(0xFFE0F7F5);
  static const onAccentContainer = Color(0xFF003734);
  static const background = Color(0xFFF5F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF5F7FA);
  static const surfaceContainer = Color(0xFFEEF2F7);
  static const onSurface = Color(0xFF172B4D);
  static const onSurfaceVariant = Color(0xFF4C5E83);
  static const outlineVariant = Color(0xFFDFE2EC);
  static const success = Color(0xFF006D30);
  static const successContainer = Color(0xFFDCFCE7);
  static const onSuccessContainer = Color(0xFF00210A);
  static const warning = Color(0xFF9B4500);
  static const warningContainer = Color(0xFFFFEDD5);
  static const onWarningContainer = Color(0xFF331200);
  static const error = Color(0xFFB91C1C);
  static const errorContainer = Color(0xFFFEE2E2);
  static const onErrorContainer = Color(0xFF93000B);
}

/// Spacing tokens on the 4/8px grid.
abstract final class BoraqSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
}

/// Corner radius tokens.
abstract final class BoraqRadius {
  static const control = BorderRadius.all(Radius.circular(8));
  static const card = BorderRadius.all(Radius.circular(12));
  static const pill = BorderRadius.all(Radius.circular(999));
}

abstract final class BoraqMotion {
  static const stateChange = Duration(milliseconds: 150);
}

/// Typography tokens. Digits are tabular so figures align in columns.
abstract final class BoraqText {
  static const _sans = 'IBMPlexSansArabic';
  static const _tabular = [FontFeature.tabularFigures()];

  static const displayMd = TextStyle(
    fontFamily: _sans,
    fontSize: 36,
    height: 44 / 36,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const headlineLg = TextStyle(
    fontFamily: _sans,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const headlineMd = TextStyle(
    fontFamily: _sans,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
  );
  static const titleLg = TextStyle(
    fontFamily: _sans,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
  );
  static const titleMd = TextStyle(
    fontFamily: _sans,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
  );
  static const bodyMd = TextStyle(
    fontFamily: _sans,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    fontFeatures: _tabular,
  );
  static const bodySm = TextStyle(
    fontFamily: _sans,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    fontFeatures: _tabular,
  );
  static const labelLg = TextStyle(
    fontFamily: _sans,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
  static const labelMd = TextStyle(
    fontFamily: _sans,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
  static const monoMd = TextStyle(
    fontFamily: 'IBMPlexMono',
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
  );
}

extension BoraqTextColor on TextStyle {
  TextStyle on(Color color) => copyWith(color: color);
}

abstract final class BoraqTheme {
  /// The same look with controls large enough for a thumb.
  static ThemeData get mobile {
    final base = light;
    const touchSize = Size(48, 48);
    return base.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: base.filledButtonTheme.style?.copyWith(
          minimumSize: const WidgetStatePropertyAll(touchSize),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          minimumSize: const WidgetStatePropertyAll(touchSize),
          textStyle: const WidgetStatePropertyAll(BoraqText.labelLg),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: BoraqColors.surface,
        foregroundColor: BoraqColors.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: BoraqText.titleLg.on(BoraqColors.onSurface),
        shape: const Border(
          bottom: BorderSide(color: BoraqColors.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: BoraqColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: BoraqColors.primaryContainer,
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: BoraqColors.primary),
        ),
        labelTextStyle: WidgetStatePropertyAll(
          BoraqText.labelMd.on(BoraqColors.onSurface),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: BoraqColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
    );
  }

  static ThemeData get light {
    const fieldBorder = OutlineInputBorder(
      borderRadius: BoraqRadius.control,
      borderSide: BorderSide(color: BoraqColors.outlineVariant),
    );
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BoraqRadius.control,
    );
    return ThemeData(
      useMaterial3: true,
      // Keep the design's control heights; desktop defaults to compact.
      visualDensity: VisualDensity.standard,
      fontFamily: 'IBMPlexSansArabic',
      scaffoldBackgroundColor: BoraqColors.background,
      colorScheme: const ColorScheme.light(
        primary: BoraqColors.primary,
        onPrimary: BoraqColors.onPrimary,
        primaryContainer: BoraqColors.primaryContainer,
        onPrimaryContainer: BoraqColors.primary,
        secondary: BoraqColors.secondary,
        onSecondary: BoraqColors.onSecondary,
        surface: BoraqColors.surface,
        onSurface: BoraqColors.onSurface,
        onSurfaceVariant: BoraqColors.onSurfaceVariant,
        outline: BoraqColors.outlineVariant,
        outlineVariant: BoraqColors.outlineVariant,
        error: BoraqColors.error,
      ),
      textTheme:
          const TextTheme(
            titleLarge: BoraqText.titleLg,
            titleMedium: BoraqText.titleMd,
            bodyLarge: BoraqText.bodyMd,
            bodyMedium: BoraqText.bodyMd,
            bodySmall: BoraqText.bodySm,
            labelLarge: BoraqText.labelLg,
            labelMedium: BoraqText.labelMd,
          ).apply(
            bodyColor: BoraqColors.onSurface,
            displayColor: BoraqColors.onSurface,
          ),
      dividerTheme: const DividerThemeData(
        color: BoraqColors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: buttonShape,
          textStyle: BoraqText.labelLg,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          minimumSize: const Size(0, 38),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          backgroundColor: BoraqColors.surface,
          foregroundColor: BoraqColors.primary,
          side: const BorderSide(color: BoraqColors.outlineVariant),
          textStyle: BoraqText.labelMd,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 32),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          foregroundColor: BoraqColors.primary,
          textStyle: BoraqText.labelMd,
        ),
      ),
      inputDecorationTheme: const InputDecorationThemeData(
        filled: true,
        fillColor: BoraqColors.surfaceContainerLow,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        disabledBorder: fieldBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BoraqRadius.control,
          borderSide: BorderSide(color: BoraqColors.secondary, width: 2),
        ),
      ),
      menuTheme: const MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(BoraqColors.surface),
          surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
          padding: WidgetStatePropertyAll(EdgeInsets.all(6)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BoraqRadius.card,
              side: BorderSide(color: BoraqColors.outlineVariant),
            ),
          ),
        ),
      ),
      menuButtonTheme: const MenuButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(BoraqText.bodyMd),
          minimumSize: WidgetStatePropertyAll(Size(150, 40)),
          shape: WidgetStatePropertyAll(buttonShape),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BoraqColors.primary,
        contentTextStyle: BoraqText.bodyMd.on(BoraqColors.onPrimary),
        shape: buttonShape,
      ),
    );
  }
}
