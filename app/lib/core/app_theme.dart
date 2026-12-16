import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'theme.dart';
import 'theme_style.dart';

/// Builds the AMIR OS [ThemeData] — dark-first, flat, minimal.
/// Builds the [ThemeData] for [style].
///
/// This is where a style stops being a border treatment and becomes the app:
/// the page background, every text weight and size, buttons, inputs, dialogs,
/// sheets and dividers all come from the same `AmosStyleTokens` recipe, so
/// switching style moves the whole interface at once.
ThemeData buildAmosTheme([AmosThemeStyle style = AmosThemeStyle.glassmorphism]) {
  final t = tokensFor(style);

  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: false,
    scaffoldBackgroundColor: t.scaffold,
    fontFamily: AmosType.fontFamily,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(t.inputRadius)),
    borderSide: BorderSide(color: t.borderWidth > 0 ? t.border.top.color : AmosColors.border),
  );

  return base.copyWith(
    colorScheme: const ColorScheme.dark(
      primary: AmosColors.primary,
      secondary: AmosColors.boneWhite,
      surface: AmosColors.surface,
      error: AmosColors.error,
      onPrimary: AmosColors.textOnPrimary,
      onSecondary: AmosColors.background,
      onSurface: AmosColors.textPrimary,
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AmosColors.surface,
      foregroundColor: AmosColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AmosType.h2,
      iconTheme: IconThemeData(color: AmosColors.textSecondary),
      toolbarHeight: 56,
    ),
    cardTheme: CardTheme(
      color: AmosColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusLg),
        side: BorderSide(color: t.borderWidth > 0 ? t.border.top.color : AmosGlass.edge),
      ),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: AmosColors.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.dialogRadius),
        side: BorderSide(color: t.borderWidth > 0 ? t.border.top.color : AmosGlass.edgeStrong),
      ),
      titleTextStyle: AmosType.h2,
      contentTextStyle: AmosType.body,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.inputFill,
      hintStyle: AmosType.body.copyWith(color: AmosColors.textMuted),
      labelStyle: AmosType.bodySmall,
      floatingLabelStyle: const TextStyle(color: AmosColors.primary),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AmosSpacing.lg, vertical: 14),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AmosColors.primary, width: 1.2),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AmosColors.error),
      ),
    ),
    // Interaction feedback stays quiet: a short Cherry Red wash on hover and
    // press, never a colour change. Selection is the same red, always.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: MaterialStatePropertyAll<Color?>(
            t.buttonGradient == null ? t.buttonFill : Colors.transparent),
        foregroundColor:
            const MaterialStatePropertyAll<Color?>(AmosColors.textOnPrimary),
        disabledBackgroundColor:
            const MaterialStatePropertyAll<Color?>(AmosColors.surfaceRaised),
        disabledForegroundColor:
            const MaterialStatePropertyAll<Color?>(AmosColors.textMuted),
        elevation: MaterialStatePropertyAll<double>(
            t.buttonShadow.isEmpty ? 0 : 4),
        shadowColor: MaterialStatePropertyAll<Color?>(
            t.buttonShadow.isEmpty ? Colors.transparent : t.buttonShadow.first.color),
        padding: const MaterialStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
        shape: MaterialStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.buttonRadius),
          ),
        ),
        textStyle: MaterialStatePropertyAll<TextStyle>(AmosType.button),
        overlayColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.pressed)) {
            return Colors.white.withOpacity(.22);
          }
          if (states.contains(MaterialState.hovered)) {
            return Colors.white.withOpacity(.12);
          }
          return null;
        }),
      ),
    ),    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor:
            const MaterialStatePropertyAll<Color?>(AmosColors.textPrimary),
        side: MaterialStatePropertyAll<BorderSide>(BorderSide(
            color: t.borderWidth > 0
                ? t.border.top.color
                : AmosColors.borderStrong)),
        padding: const MaterialStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
        shape: MaterialStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.buttonRadius),
          ),
        ),
        textStyle: MaterialStatePropertyAll<TextStyle>(AmosType.button),
        overlayColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.pressed) ||
              states.contains(MaterialState.hovered)) {
            return AmosColors.primary.withOpacity(.16);
          }
          return null;
        }),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AmosColors.primary,
        textStyle: AmosType.button,
        overlayColor: AmosColors.primary.withOpacity(.16),
      ),
    ),
    // Selection always reads as Cherry Red — the one place the accent is
    // allowed to speak loudly, because a selection is a deliberate choice.
    chipTheme: ChipThemeData(
      backgroundColor: AmosColors.surface,
      side: const BorderSide(color: AmosColors.border),
      selectedColor: AmosColors.primary,
      labelStyle: AmosType.bodySmall,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmosRadius.sm),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith(
        (states) => states.contains(MaterialState.selected)
            ? AmosColors.primary
            : Colors.transparent,
      ),
      side: const BorderSide(color: AmosColors.borderStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith(
        (states) => states.contains(MaterialState.selected)
            ? AmosColors.textOnPrimary
            : AmosColors.textSecondary,
      ),
      trackColor: MaterialStateProperty.resolveWith(
        (states) => states.contains(MaterialState.selected)
            ? AmosColors.primary
            : AmosColors.surfaceRaised,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: t.dividerColor,
      thickness: t.dividerColor.opacity > .5 ? 2 : 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AmosColors.surfaceRaised,
      contentTextStyle: AmosType.body,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmosRadius.md),
        side: const BorderSide(color: AmosColors.borderStrong),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AmosColors.textSecondary,
      textColor: AmosColors.textPrimary,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AmosColors.primary,
      linearTrackColor: AmosColors.surfaceRaised,
    ),
    tabBarTheme: const TabBarTheme(
      labelColor: AmosColors.primary,
      unselectedLabelColor: AmosColors.textSecondary,
      indicatorColor: AmosColors.primary,
      indicatorSize: TabBarIndicatorSize.label,
      overlayColor: MaterialStatePropertyAll<Color?>(Color(0x14FFFFFF)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AmosColors.surfaceRaised,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmosRadius.md),
        side: const BorderSide(color: AmosColors.borderStrong),
      ),
      textStyle: AmosType.body,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AmosColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AmosColors.borderStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(t.dialogRadius)),
        side: BorderSide(color: t.borderWidth > 0 ? t.border.top.color : AmosGlass.edge),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AmosColors.surface,
      hourMinuteColor: AmosColors.surfaceRaised,
      hourMinuteTextColor: AmosColors.textPrimary,
      dayPeriodColor: AmosColors.surfaceRaised,
      dayPeriodTextColor: AmosColors.textPrimary,
      dialBackgroundColor: AmosColors.surfaceRaised,
      dialHandColor: AmosColors.primary,
      dialTextColor: AmosColors.textPrimary,
      entryModeIconColor: AmosColors.primary,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AmosColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: AmosColors.surfaceRaised,
      headerForegroundColor: AmosColors.textPrimary,
      dayForegroundColor: MaterialStatePropertyAll(Colors.white),
      dayBackgroundColor: MaterialStatePropertyAll(Colors.transparent),
      todayForegroundColor:
          const MaterialStatePropertyAll(AmosColors.primary),
      todayBorder: const BorderSide(color: AmosColors.primary),
    ),
    // Soft, short, iOS-like page transitions — nothing bouncy, nothing long.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: AmosColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AmosColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AmosColors.primarySoft,
      labelTextStyle: MaterialStatePropertyAll(
        AmosType.caption.copyWith(color: AmosColors.textSecondary),
      ),
      iconTheme: MaterialStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(MaterialState.selected)
              ? AmosColors.primary
              : AmosColors.textSecondary,
        ),
      ),
    ),
  );
}

const List<LocalizationsDelegate<dynamic>> amosLocalizationsDelegates = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

const List<Locale> amosSupportedLocales = [
  Locale('fa'),
  Locale('en'),
];
