import 'package:flutter/material.dart';

/// AMIR OS design tokens — the single source of truth for the visual identity.
///
/// **BLACKRIDGE EDITION**
///
/// Jet Black carries the interface, Smoke Grey organises it, and Cherry Red is
/// the signature — never the dominant colour. The rule of thirds is 70 % black
/// / 20 % grey / 10 % red: red only appears on primary actions, current
/// selections and deliberate points of emphasis, so that when it does show up
/// it commands attention.
///
/// Surfaces are smoky glass: translucent fills over the deep black canvas,
/// hairline edges, and a faint cherry reflection on a few panels.
class AmosColors {
  AmosColors._();

  // ---------------------------------------------------------------- canvas
  /// Jet Black — the 70 %, the page itself.
  static const Color background = Color(0xFF0B0B0C);

  /// Deep Graphite — cards.
  static const Color surface = Color(0xFF18191C);

  /// Dark Titanium — raised panels, inputs, toolbars.
  static const Color surfaceRaised = Color(0xFF25262A);

  /// One step above Titanium, for hover / pressed feedback.
  static const Color surfaceHover = Color(0xFF2E2F34);

  /// Hairline separators — deliberately quiet.
  static const Color border = Color(0xFF2A2B30);
  static const Color borderStrong = Color(0xFF3C3D44);

  // ------------------------------------------------------------- identity
  /// Cherry Red — the 10 %. AMIR OS's signature.
  static const Color primary = Color(0xFFC8102E);
  static const Color primaryDark = Color(0xFFA50D26);
  static const Color primarySoft = Color(0xFF2B0F16);

  /// A barely-there cherry wash for the glass sheen.
  static const Color primarySheen = Color(0x14C8102E);

  // ----------------------------------------------------------------- text
  /// Pure White — primary text.
  static const Color textPrimary = Color(0xFFF5F5F5);

  /// Smoke Grey — the 20 %, secondary text and neutral elements.
  static const Color textSecondary = Color(0xFF8A8D93);
  static const Color textMuted = Color(0xFF5E6066);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  /// Kept for readability checks against Cherry Red fills.
  static const Color boneWhite = textPrimary;

  // --------------------------------------------------------------- status
  /// Controlled, limited use — these must not compete with Cherry Red.
  static const Color success = Color(0xFF4A9E6B);
  static const Color warning = Color(0xFFD9922B);
  static const Color error = Color(0xFFD84343);
  static const Color info = Color(0xFF8A8D93);

  // --------------------------------------------------------------- charts
  static const List<Color> chartSeries = [
    primary,
    Color(0xFF7A8A99),
    Color(0xFFB8A47E),
    Color(0xFF5C7A6B),
    Color(0xFF8B6F8E),
  ];
}

/// Glassmorphism tokens.
///
/// Two flavours:
///   * [AmosGlass.fill] — a translucent wash used by nearly every card; it reads
///     as smoked glass without the cost of a live blur.
///   * [AmosGlass.blurSigma] — for true `BackdropFilter` surfaces: nav bars,
///     sheets, dialogs and the FAB, where something is actually behind them.
class AmosGlass {
  AmosGlass._();

  /// ~4 % white — the default panel wash.
  static const Color fill = Color(0x0BFFFFFF);

  /// ~7 % white — for panels that need to sit forward (inputs, active rows).
  static const Color fillStrong = Color(0x12FFFFFF);

  /// ~9 % white — pressed / hovered.
  static const Color fillPressed = Color(0x17FFFFFF);

  /// The hairline edge: very subtle grey, never a hard outline.
  static const Color edge = Color(0x14FFFFFF);

  /// A slightly more present edge for focused surfaces.
  static const Color edgeStrong = Color(0x24FFFFFF);

  /// Cherry reflection — used sparingly on a handful of panels.
  static const Color sheen = Color(0x14C8102E);

  /// Backdrop blur radius for true glass surfaces.
  static const double blurSigma = 20;

  /// Corner radius applied to glass panels by default.
  static const double radius = AmosRadius.lg;

  /// The standard panel decoration: smoked glass + hairline edge.
  ///
  /// [sheen] adds a diagonal cherry wash from the top-start corner — the
  /// "red reflection" — kept under ~8 % so it reads as light, not as colour.
  static BoxDecoration box({
    double radius = AmosRadius.lg,
    bool sheen = false,
    bool strong = false,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: strong ? fillStrong : fill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? edge),
      gradient: sheen
          ? const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              stops: [0, .45, 1],
              colors: [sheenColor, Colors.transparent, Colors.transparent],
            )
          : null,
    );
  }

  static const Color sheenColor = Color(0x14C8102E);
}

/// Spacing scale (4 pt grid).
class AmosSpacing {
  AmosSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// Corner radius.
///
/// Luxury-minimal rather than industrial: panels get a generous, consistent
/// curve so the interface reads as one continuous surface instead of a grid of
/// boxes. The pill radius is for chips and status markers only.
class AmosRadius {
  AmosRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;
}

/// Typography scale built on Vazirmatn.
class AmosType {
  AmosType._();

  static const String fontFamily = 'Vazirmatn';

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AmosColors.textPrimary,
    letterSpacing: 0,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AmosColors.textPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.5,
    color: AmosColors.textPrimary,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.5,
    color: AmosColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.7,
    color: AmosColors.textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: AmosColors.textSecondary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: AmosColors.textMuted,
    letterSpacing: .2,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AmosColors.textOnPrimary,
  );

  static const TextStyle numberLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AmosColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
