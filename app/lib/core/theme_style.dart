import 'package:flutter/material.dart';

import 'theme.dart';

/// The ten switchable visual styles.
///
/// Each one is a *surface treatment*, not a separate palette: they all sit on
/// the BLACKRIDGE canvas and use the same Cherry Red accent. What changes is
/// how depth, borders, radii and fill are expressed — which is exactly what
/// distinguishes these styles from one another.
enum AmosThemeStyle {
  skeuomorphism,
  neumorphism,
  glassmorphism,
  claymorphism,
  brutalism,
  minimalism,
  maximalism,
  liquidGlass,
  bentoGrid,
  spatialUI;

  String get fa => switch (this) {
        skeuomorphism => 'اسکیومورفیسم',
        neumorphism => 'نیومورفیسم',
        glassmorphism => 'گلس مورفیسم',
        claymorphism => 'کلیمورفیسم',
        brutalism => 'بروتالیسم',
        minimalism => 'مینیمالیسم',
        maximalism => 'ماکسیمالیسم',
        liquidGlass => 'لیکوئید گلس',
        bentoGrid => 'بنتو گرید',
        spatialUI => 'اسپیشال UI',
      };

  String get en => switch (this) {
        skeuomorphism => 'Skeuomorphism',
        neumorphism => 'Neumorphism',
        glassmorphism => 'Glassmorphism',
        claymorphism => 'Claymorphism',
        brutalism => 'Brutalism',
        minimalism => 'Minimalism',
        maximalism => 'Maximalism',
        liquidGlass => 'Liquid Glass',
        bentoGrid => 'Bento Grid',
        spatialUI => 'Spatial UI',
      };

  /// One line describing what the style actually does, so the picker teaches
  /// instead of just naming.
  String get blurb => switch (this) {
        skeuomorphism => 'عمق واقع‌گرایانه با گرادیان، برجستگی و سایهٔ محیطی',
        neumorphism => 'حجم نرم هم‌سطح با زمینه؛ دو سایهٔ متضاد',
        glassmorphism => 'شیشهٔ دودی با لبهٔ مویی و تاری پس‌زمینه',
        claymorphism => 'حبابی و پف‌کرده؛ دو سایهٔ داخلی روی پرکنندهٔ روشن',
        brutalism => 'قاب ضخیم، گوشهٔ تیز و سایهٔ جابه‌جای سخت',
        minimalism => 'تخت، بی‌سایه؛ فقط رنگ، فاصله و تایپوگرافی',
        maximalism => 'رنگ اشباع، گرادیان پرجلوه و سایهٔ رنگی',
        liquidGlass => 'شیشهٔ انعکاسی با لبهٔ روشن و عمق لایه‌ای',
        bentoGrid => 'کاشی‌های یکدست با گوشهٔ مربعی و بدون سایه',
        spatialUI => 'سلسله‌مراتب ارتفاع؛ سایهٔ عمیق و لایه‌بندی z',
      };

  /// The persisted key in the `settings` table.
  static AmosThemeStyle fromId(String? id) =>
      AmosThemeStyle.values.firstWhere((s) => s.name == id,
          orElse: () => AmosThemeStyle.glassmorphism);
}

/// Everything that differs between the ten styles, resolved once per draw.
class AmosStyleTokens {
  const AmosStyleTokens({
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.radiusXl,
    required this.borderWidth,
    required this.border,
    required this.shadow,
    required this.fill,
    this.gradient,
    this.blurSigma = 0,
    this.bevel = false,
    this.sheen = false,
    this.gutter = AmosSpacing.lg,
    this.flat = false,
    this.scaffold = const Color(0xFF0B0B0C),
    this.weightDelta = 0,
    this.fontScale = 1,
    this.letterSpacing = 0,
    this.buttonRadius = 14,
    this.buttonFill = const Color(0xFFC8102E),
    this.buttonGradient,
    this.buttonShadow = const [
      BoxShadow(color: Color(0x4D000000), blurRadius: 20, offset: Offset(0, 8)),
    ],
    this.inputFill = const Color(0x0FFFFFFF),
    this.inputRadius = 14,
    this.dialogRadius = 22,
    this.dividerColor = const Color(0x14FFFFFF),
    this.navRadius = 24,
    this.navFill = const Color(0xE618191C),
  });

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusXl;

  /// Width of the outline drawn around a surface.
  final double borderWidth;

  /// The outline itself. Directional borders are used to fake a lit edge.
  final Border border;

  /// Outer shadows — depth.
  final List<BoxShadow> shadow;

  /// Surface fill.
  final Color fill;

  /// Optional fill gradient, layered over [fill].
  final Gradient? gradient;

  /// Backdrop blur for true glass; `0` disables it.
  final double blurSigma;

  /// Draw a bright top-edge highlight (the lit bevel of Liquid Glass).
  final bool bevel;

  /// Allow the Cherry Red diagonal reflection.
  final bool sheen;

  /// Page gutter.
  final double gutter;

  /// True when the style deliberately has no depth at all.
  final bool flat;

  // ---------------------------------------------------- whole-app tokens
  //
  // These are what make a style *be* a style rather than a border treatment:
  // they drive ThemeData and every `AmosType` read, so the typography, the
  // page background, buttons, inputs, dialogs and dividers all move together.

  /// Page background.
  final Color scaffold;

  /// Added to every font weight. `+100` lifts body copy from w400 to w500;
  /// Brutalism uses `+200` so even captions read as headings.
  final int weightDelta;

  /// Multiplied into every font size.
  final double fontScale;

  /// Added to every letter-spacing value, in logical pixels.
  final double letterSpacing;

  // controls
  final double buttonRadius;
  final Color buttonFill;
  final Gradient? buttonGradient;
  final List<BoxShadow> buttonShadow;
  final Color inputFill;
  final double inputRadius;
  final double dialogRadius;
  final Color dividerColor;
  final double navRadius;
  final Color navFill;

  BorderRadius get radius => BorderRadius.circular(radiusLg);

  double radiusFor(double fallback) {
    if (fallback <= AmosRadius.sm) return radiusSm;
    if (fallback <= AmosRadius.md) return radiusMd;
    if (fallback <= AmosRadius.lg) return radiusLg;
    return radiusXl;
  }

  /// The standard surface decoration for this style.
  BoxDecoration decoration({double? radius, bool strong = false, bool allowSheen = true}) {
    final r = BorderRadius.circular(radius ?? radiusLg);
    final List<BoxShadow> shadows = strong
        ? [
            for (final s in shadow)
              BoxShadow(
                color: s.color
                    .withOpacity((s.color.opacity * 1.35).clamp(0, 1).toDouble()),
                blurRadius: s.blurRadius * 1.25,
                spreadRadius: s.spreadRadius,
                offset: s.offset,
              ),
          ]
        : shadow;

    return BoxDecoration(
      color: gradient == null ? fill : null,
      gradient: gradient,
      borderRadius: r,
      border: borderWidth > 0 ? border : null,
      boxShadow: shadows,
    );
  }
}

// ---------------------------------------------------------------------------
// The ten recipes
// ---------------------------------------------------------------------------

AmosStyleTokens tokensFor(AmosThemeStyle style) {
  switch (style) {
    case AmosThemeStyle.skeuomorphism:
      // Physical objects: a lit top edge, a weighted bottom shadow, a brushed
      // vertical gradient, and square-ish corners that read as machined metal.
      return const AmosStyleTokens(
        radiusSm: 8,
        radiusMd: 12,
        radiusLg: 16,
        radiusXl: 22,
        borderWidth: 1,
        border: Border.fromBorderSide(BorderSide(
            color: Color(0x33000000), width: 1, style: BorderStyle.solid)),
        shadow: [
          BoxShadow(color: Color(0x8A000000), blurRadius: 16, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x2EFFFFFF), blurRadius: 1, offset: Offset(0, 1)),
        ],
                fill: Color(0xFF1B1C20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x1FFFFFFF), Color(0x00000000), Color(0x14000000)],
          stops: [0.0, 0.45, 1.0],
        ),
        bevel: true,
        gutter: 14,

        scaffold: Color(0xFF121316),
        weightDelta: 100,
        letterSpacing: 0.1,
        buttonRadius: 12,
        buttonFill: Color(0xFF2A2C31),
        buttonGradient: LinearGradient(
          begin: AlignmentDirectional.topCenter,
          end: AlignmentDirectional.bottomCenter,
          colors: [Color(0xFF34373D), Color(0xFF1E1F24)],
        ),
        buttonShadow: [
          BoxShadow(
              color: Color(0x8A000000), blurRadius: 14, offset: Offset(0, 7)),
        ],
        inputFill: Color(0xFF1B1C20),
        inputRadius: 10,
        dialogRadius: 16,
        dividerColor: Color(0x22000000),
        navRadius: 16,
      );

    case AmosThemeStyle.neumorphism:
      // Same-colour fill as the canvas is the whole trick — the form comes
      // from two opposed shadows. A hairline stays on for contrast, because
      // pure neumorphism fails WCAG on interactive controls.
      return const AmosStyleTokens(
        radiusSm: 14,
        radiusMd: 20,
        radiusLg: 26,
        radiusXl: 34,
        borderWidth: 1,
        border: Border(
          top: BorderSide(color: Color(0x1FFFFFFF), width: 1),
          left: BorderSide(color: Color(0x0DFFFFFF), width: 1),
          right: BorderSide(color: Color(0x0DFFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x08FFFFFF), width: 1),
        ),
        shadow: [
          BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(7, 7)),
          BoxShadow(color: Color(0x1FFFFFFF), blurRadius: 16, offset: Offset(-7, -7)),
        ],
                fill: Color(0xFF17181B),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0x12FFFFFF), Color(0x00000000), Color(0x1A000000)],
          stops: [0.0, 0.5, 1.0],
        ),
        gutter: 16,

        scaffold: Color(0xFF17181B),
        letterSpacing: 0.1,
        buttonRadius: 20,
        buttonFill: Color(0xFF17181B),
        buttonShadow: [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 18, offset: Offset(7, 7)),
          BoxShadow(
              color: Color(0x1FFFFFFF), blurRadius: 16, offset: Offset(-7, -7)),
        ],
        inputFill: Color(0xFF17181B),
        inputRadius: 16,
        dialogRadius: 26,
        dividerColor: Color(0x0DFFFFFF),
        navRadius: 26,
      );

    case AmosThemeStyle.glassmorphism:
      // The BLACKRIDGE default: smoked glass, hairline edge, live blur.
      return const AmosStyleTokens(
        radiusSm: 10,
        radiusMd: 14,
        radiusLg: 18,
        radiusXl: 24,
        borderWidth: 1,
        // A lit edge, not a wire: bright across the top, quiet down the sides.
        border: Border(
          top: BorderSide(color: Color(0x2EFFFFFF), width: 1),
          left: BorderSide(color: Color(0x12FFFFFF), width: 1),
          right: BorderSide(color: Color(0x12FFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x0AFFFFFF), width: 1),
        ),
        shadow: [
          BoxShadow(color: Color(0x4D000000), blurRadius: 24, offset: Offset(0, 10)),
        ],
        fill: Color(0x0BFFFFFF),
        blurSigma: 16,
        gutter: 16,
      );

    case AmosThemeStyle.claymorphism:
      // Puffy and toy-like: two inner shadows carve the shape out of a fill
      // that is *lighter* than the canvas, which is what keeps contrast up.
      return const AmosStyleTokens(
        radiusSm: 16,
        radiusMd: 22,
        radiusLg: 28,
        radiusXl: 36,
        borderWidth: 0,
        border: Border(),
        shadow: [
          BoxShadow(color: Color(0x4D000000), blurRadius: 14, offset: Offset(0, 8)),
        ],
                fill: Color(0xFF22242B),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0x1FFFFFFF), Color(0x00000000), Color(0x2E000000)],
          stops: [0.0, 0.4, 1.0],
        ),
        gutter: 18,

        scaffold: Color(0xFF141519),
        weightDelta: 100,
        fontScale: 1.03,
        buttonRadius: 22,
        buttonFill: Color(0xFF2E3138),
        buttonShadow: [
          BoxShadow(
              color: Color(0x4D000000), blurRadius: 14, offset: Offset(0, 8)),
        ],
        inputFill: Color(0xFF22242B),
        inputRadius: 22,
        dialogRadius: 30,
        dividerColor: Color(0x14FFFFFF),
        navRadius: 30,
      );

    case AmosThemeStyle.brutalism:
      // Anti-refinement: bone-coloured 2px rule, zero radius, and a hard
      // offset shadow with no blur at all.
      return const AmosStyleTokens(
        radiusSm: 0,
        radiusMd: 2,
        radiusLg: 4,
        radiusXl: 6,
        borderWidth: 2,
        border: Border.fromBorderSide(BorderSide(
            color: Color(0xFFEDE9E3), width: 2, style: BorderStyle.solid)),
        // Bone, not black: the scaffold is pure black, so a black offset
        // shadow would simply vanish. A light hard shadow is what makes the
        // brutalist "cut out and paste" read on a dark ground.
        shadow: [
          BoxShadow(
              color: Color(0xFFEDE9E3), blurRadius: 0, offset: Offset(6, 6)),
        ],
        fill: Color(0xFF141518),
        gutter: 12,
        flat: true,
        scaffold: Color(0xFF000000),
        weightDelta: 200,
        fontScale: 1.02,
        letterSpacing: -0.2,
        buttonRadius: 0,
        buttonFill: Color(0xFFC8102E),
        buttonShadow: [
          BoxShadow(
              color: Color(0xFFEDE9E3), blurRadius: 0, offset: Offset(6, 6)),
        ],
        inputFill: Color(0xFF0A0A0B),
        inputRadius: 0,
        dialogRadius: 0,
        dividerColor: Color(0xFFEDE9E3),
        navRadius: 0,
      );

    case AmosThemeStyle.minimalism:
      // Flat 3.0: no depth, just a micro-shadow so affordance survives.
      return const AmosStyleTokens(
        radiusSm: 6,
        radiusMd: 10,
        radiusLg: 14,
        radiusXl: 18,
        borderWidth: 1,
        border: Border(
          top: BorderSide(color: Color(0x17FFFFFF), width: 1),
          left: BorderSide(color: Color(0x0FFFFFFF), width: 1),
          right: BorderSide(color: Color(0x0FFFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x08FFFFFF), width: 1),
        ),
        shadow: [
          BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
        fill: Color(0x05FFFFFF),
        gutter: 16,
        flat: true,

        weightDelta: -100,
        fontScale: 0.97,
        letterSpacing: 0.3,
        buttonRadius: 10,
        buttonShadow: [],
        inputFill: Color(0x00000000),
        inputRadius: 8,
        dialogRadius: 14,
        dividerColor: Color(0x0FFFFFFF),
        navRadius: 0,
      );

    case AmosThemeStyle.maximalism:
      // Ornament is the point: a tinted fill, a Cherry-to-violet wash, and a
      // coloured shadow so the accent gets to be loud.
      return const AmosStyleTokens(
        radiusSm: 14,
        radiusMd: 20,
        radiusLg: 26,
        radiusXl: 34,
        borderWidth: 1,
        border: Border.fromBorderSide(BorderSide(
            color: Color(0x59C8102E), width: 1, style: BorderStyle.solid)),
        shadow: [
          BoxShadow(color: Color(0x66C8102E), blurRadius: 22, offset: Offset(0, 10)),
          BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 16)),
        ],
        fill: Color(0xFF1B1620),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0x2E2E0C4C), Color(0x0A0A0A12)],
        ),
        sheen: true,
        gutter: 18,

        scaffold: Color(0xFF121016),
        weightDelta: 100,
        fontScale: 1.06,
        letterSpacing: -0.3,
        buttonRadius: 999,
        buttonGradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFFC8102E), Color(0xFF6B2FD6)],
        ),
        buttonShadow: [
          BoxShadow(
              color: Color(0x66C8102E), blurRadius: 22, offset: Offset(0, 10)),
        ],
        inputFill: Color(0x1A1B1620),
        inputRadius: 18,
        dialogRadius: 28,
        dividerColor: Color(0x59C8102E),
        navRadius: 999,
      );

    case AmosThemeStyle.liquidGlass:
      // Apple's 2025 material: heavier blur, a vertical translucency ramp and
      // a bright top-edge highlight that reads as a lit bevel.
      return const AmosStyleTokens(
        radiusSm: 16,
        radiusMd: 22,
        radiusLg: 30,
        radiusXl: 40,
        borderWidth: 1,
        border: Border(
          top: BorderSide(color: Color(0x4DFFFFFF), width: 1),
          left: BorderSide(color: Color(0x1FFFFFFF), width: 1),
          right: BorderSide(color: Color(0x1FFFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x0DFFFFFF), width: 1),
        ),
        shadow: [
          BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 16)),
        ],
                fill: Color(0x1AFFFFFF),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x24FFFFFF), Color(0x08FFFFFF)],
          stops: [0.0, 1.0],
        ),
        blurSigma: 28,
        bevel: true,
        sheen: true,
        gutter: 20,

        letterSpacing: 0.2,
        buttonRadius: 999,
        buttonFill: Color(0xE6C8102E),
        buttonShadow: [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10)),
        ],
        inputFill: Color(0x1AFFFFFF),
        inputRadius: 999,
        dialogRadius: 36,
        dividerColor: Color(0x1FFFFFFF),
        navRadius: 999,
      );

    case AmosThemeStyle.bentoGrid:
      // A layout style first: uniform squircles, flat fill, no shadow at all
      // — the grid itself carries the hierarchy.
      return const AmosStyleTokens(
        radiusSm: 14,
        radiusMd: 16,
        radiusLg: 18,
        radiusXl: 20,
        borderWidth: 1,
        border: Border(
          top: BorderSide(color: Color(0x29FFFFFF), width: 1),
          left: BorderSide(color: Color(0x1FFFFFFF), width: 1),
          right: BorderSide(color: Color(0x1FFFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x14FFFFFF), width: 1),
        ),
        shadow: [],
        fill: Color(0x0AFFFFFF),
        gutter: 12,
        flat: true,

        weightDelta: 100,
        fontScale: 0.97,
        buttonRadius: 14,
        buttonShadow: [],
        inputFill: Color(0x0AFFFFFF),
        inputRadius: 14,
        dialogRadius: 18,
        dividerColor: Color(0x1FFFFFFF),
        navRadius: 18,
      );

    case AmosThemeStyle.spatialUI:
      // Depth as information: one deep ambient shadow plus a tight contact
      // shadow, so raised things genuinely read as raised.
      return const AmosStyleTokens(
        radiusSm: 12,
        radiusMd: 16,
        radiusLg: 22,
        radiusXl: 28,
        borderWidth: 1,
        border: Border(
          top: BorderSide(color: Color(0x29FFFFFF), width: 1),
          left: BorderSide(color: Color(0x1AFFFFFF), width: 1),
          right: BorderSide(color: Color(0x1AFFFFFF), width: 1),
          bottom: BorderSide(color: Color(0x0FFFFFFF), width: 1),
        ),
        shadow: [
          BoxShadow(color: Color(0x73000000), blurRadius: 34, offset: Offset(0, 20)),
          BoxShadow(color: Color(0x29000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
        fill: Color(0x10FFFFFF),
        blurSigma: 10,
        gutter: 20,

        letterSpacing: 0.1,
        buttonRadius: 16,
        buttonShadow: [
          BoxShadow(
              color: Color(0x73000000), blurRadius: 30, offset: Offset(0, 16)),
        ],
        inputFill: Color(0x10FFFFFF),
        inputRadius: 16,
        dialogRadius: 26,
        dividerColor: Color(0x1AFFFFFF),
        navRadius: 26,
      );
  }
}

/// Holds the active style for the subtree.
///
/// The resolved value is mirrored into [current] so pure helpers that have no
/// `BuildContext` — `AmosGlass.box()` being the main one — can still follow the
/// selection. The mirror is written at the top of the app's `build()`, which
/// always runs before any descendant paints.
class AmosStyleScope extends InheritedWidget {
  const AmosStyleScope({super.key, required this.style, required super.child});

  final AmosThemeStyle style;

  /// Last value handed to a scope. Defaults to the BLACKRIDGE default.
  static AmosThemeStyle current = AmosThemeStyle.glassmorphism;

  /// Cached tokens for [current]; cheap enough to recompute, but this keeps
  /// hot paths from allocating.
  static AmosStyleTokens get tokens => tokensFor(current);

  static AmosThemeStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmosStyleScope>()?.style ??
      current;

  static AmosStyleTokens tokensOf(BuildContext context) => tokensFor(of(context));

  @override
  bool updateShouldNotify(AmosStyleScope oldWidget) => style != oldWidget.style;
}
