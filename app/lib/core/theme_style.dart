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
    required this.inset,
    required this.fill,
    this.gradient,
    this.blurSigma = 0,
    this.bevel = false,
    this.sheen = false,
    this.gutter = AmosSpacing.lg,
    this.flat = false,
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

  /// Inner shadows — the "moulded" look used by clay and neu.
  final List<BoxShadow> inset;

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
      boxShadow: [...shadows, ...inset],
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
        inset: [
          BoxShadow(
              color: Color(0x1FFFFFFF),
              blurRadius: 1,
              offset: Offset(0, 1),
              inset: true),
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
        inset: [
          BoxShadow(
              color: Color(0x14FFFFFF),
              blurRadius: 6,
              offset: Offset(-3, -3),
              inset: true),
        ],
        fill: Color(0xFF17181B),
        gutter: 16,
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
        inset: [],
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
        inset: [
          BoxShadow(
              color: Color(0x26FFFFFF),
              blurRadius: 5,
              offset: Offset(-4, -4),
              inset: true),
          BoxShadow(
              color: Color(0x59000000),
              blurRadius: 6,
              offset: Offset(4, 4),
              inset: true),
        ],
        fill: Color(0xFF22242B),
        gutter: 18,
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
        shadow: [
          BoxShadow(color: Color(0xFF000000), blurRadius: 0, offset: Offset(7, 7)),
        ],
        inset: [],
        fill: Color(0xFF141518),
        gutter: 12,
        flat: true,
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
        inset: [],
        fill: Color(0x05FFFFFF),
        gutter: 16,
        flat: true,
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
        inset: [],
        fill: Color(0xFF1B1620),
        gradient: LinearGradient(
          begin: Alignment.topStart,
          end: Alignment.bottomEnd,
          colors: [Color(0x2E2E0C4C), Color(0x0A0A0A12)],
        ),
        sheen: true,
        gutter: 18,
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
        inset: [
          BoxShadow(
              color: Color(0x33FFFFFF),
              blurRadius: 1,
              offset: Offset(0, 1),
              inset: true),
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
        inset: [],
        fill: Color(0x0AFFFFFF),
        gutter: 12,
        flat: true,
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
        inset: [],
        fill: Color(0x10FFFFFF),
        blurSigma: 10,
        gutter: 20,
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
