import 'theme_style.dart';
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
/// NOVA / BLACKRIDGE palette.
///
/// The product's visual identity. Four values carry the whole system:
///
/// | role | hex | share |
/// | --- | --- | --- |
/// | AMOLED canvas | `#08090B` | ~70 % |
/// | Surface | `#17191E` | ~20 % |
/// | Typography | `#E7E8EC` | text |
/// | Signature | `#C81032` | ~10 % — critical actions and states only |
class AmosColors {
  AmosColors._();

  // ---------------------------------------------------------------- canvas
  /// AMOLED `#08090B` — true near-black so OLED panels switch pixels off.
  /// The 70 %, the page itself.
  static const Color background = Color(0xFF08090B);

  /// `#17191E` — cards. One visible step above the canvas so layers read
  /// without needing a border to say so.
  static const Color surface = Color(0xFF17191E);

  /// The next layer up: raised panels, inputs, toolbars.
  static const Color surfaceRaised = Color(0xFF1F222A);

  /// One step above that, for hover / pressed feedback.
  static const Color surfaceHover = Color(0xFF262A33);

  /// Hairline separators — deliberately quiet, so whitespace does the work
  /// of separating rather than a cage of lines.
  static const Color border = Color(0xFF23262E);
  static const Color borderStrong = Color(0xFF333742);

  // ------------------------------------------------------------- identity
  /// `#C81032` — the signature. Reserved for primary actions, the current
  /// selection, and genuine alerts. Never decoration.
  static const Color primary = Color(0xFFC81032);
  static const Color primaryDark = Color(0xFFA50D26);
  static const Color primarySoft = Color(0xFF2B0F16);

  /// A barely-there signature wash for sheens.
  static const Color primarySheen = Color(0x14C81032);

  // ----------------------------------------------------------------- text
  /// `#E7E8EC` — primary text. Slightly off-white so long reads on true
  /// black do not glare.
  static const Color textPrimary = Color(0xFFE7E8EC);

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

  /// The lit top edge — brighter than the sides so a panel reads as a physical
  /// surface catching light rather than a boxed-in rectangle.
  static const Color edgeTop = Color(0x2EFFFFFF);
  static const Color edgeSide = Color(0x12FFFFFF);
  static const Color edgeBottom = Color(0x0AFFFFFF);

  /// A modern outline: bright across the top, quiet down the sides.
  static const Border litEdge = Border(
    top: BorderSide(color: edgeTop, width: 1),
    left: BorderSide(color: edgeSide, width: 1),
    right: BorderSide(color: edgeSide, width: 1),
    bottom: BorderSide(color: edgeBottom, width: 1),
  );

  /// Cherry reflection — used sparingly on a handful of panels.
  static const Color sheen = Color(0x14C8102E);

  /// Backdrop blur radius for true glass surfaces.
  static const double blurSigma = 20;

  /// Corner radius applied to glass panels by default.
  static const double radius = AmosRadius.lg;

  /// The standard panel decoration for the **active** [AmosThemeStyle].
  ///
  /// Everything that differs between the ten styles — fill, outline, depth,
  /// corner radius — comes from `AmosStyleScope.tokens`, so a single call
  /// site follows the user's selection with no changes here.
  ///
  /// [sheen] adds a diagonal cherry wash from the top-start corner — the
  /// "red reflection" — kept under ~8 % so it reads as light, not as colour.
  static BoxDecoration box({
    double radius = AmosRadius.lg,
    bool sheen = false,
    bool strong = false,
    Color? borderColor,
  }) {
    final t = AmosStyleScope.tokens;

    // A tinted fill beats a plain one: it keeps the surface legible whatever
    // sits behind it, which is the 2026 consensus on glass over content.
    // `strong` lifts the fill a few points toward white so inputs and active
    // rows sit visibly forward without needing a shadow.
    final Color fillCol = borderColor != null
        ? t.fill
        : (strong ? Color.lerp(t.fill, const Color(0xFFFFFFFF), .05)! : t.fill);

    // The outline: an explicit override wins, otherwise the style's own rule.
    // Modern framing reads as a *lit edge* rather than a uniform wire — the
    // top is always a touch brighter than the bottom.
    final Border outline = borderColor != null
        ? Border.all(color: borderColor)
        : (t.borderWidth > 0 ? t.border : const Border());

    final bool wantSheen = sheen || t.sheen;

    return BoxDecoration(
      color: t.gradient == null ? fillCol : null,
      gradient: t.gradient ??
          (wantSheen
              ? const LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  stops: [0, .45, 1],
                  colors: [sheenColor, Colors.transparent, Colors.transparent],
                )
              : null),
      borderRadius: BorderRadius.circular(
          radius == AmosRadius.lg ? t.radiusLg : t.radiusFor(radius)),
      border: outline,
      boxShadow: t.shadow,
    );
  }

  /// The `BackdropFilter` sigma for the active style; `0` means "do not blur".
  static double get activeBlur => AmosStyleScope.tokens.blurSigma;

  /// Whether the active style wants a live backdrop blur at all.
  static bool get usesBlur => AmosStyleScope.tokens.blurSigma > 0;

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

  // Bumped from 8/12/18/24: modern dark UI reads large, soft radii as
  // current and tight, small ones as wireframe. The per-style tokens still
  // override these — these are the fallbacks.
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Typography scale built on Vazirmatn.
class AmosType {
  AmosType._();

  static const String fontFamily = 'Vazirmatn';

  // Base scales. These stay const so they can be referenced at compile time;
  // the public getters below hand out a *modified* copy that reflects the
  // active AmosThemeStyle, which is what makes a style change the whole app's
  // typography rather than just its borders.
  static const TextStyle _display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AmosColors.textPrimary,
    letterSpacing: 0,
  );

  static const TextStyle _h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AmosColors.textPrimary,
  );

  static const TextStyle _h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.5,
    color: AmosColors.textPrimary,
  );

  static const TextStyle _h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.5,
    color: AmosColors.textPrimary,
  );

  static const TextStyle _body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.7,
    color: AmosColors.textPrimary,
  );

  static const TextStyle _bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.6,
    color: AmosColors.textSecondary,
  );

  static const TextStyle _caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: AmosColors.textMuted,
    letterSpacing: .2,
  );

  static const TextStyle _button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: AmosColors.textOnPrimary,
  );

  static const TextStyle _numberLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AmosColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // One memo per active style — a build reads these dozens of times and
  // copyWith is not free.
  static AmosThemeStyle? _memoStyle;
  static final Map<String, TextStyle> _memo = <String, TextStyle>{};

  static TextStyle get display => _mod('display', _display);
  static TextStyle get h1 => _mod('h1', _h1);
  static TextStyle get h2 => _mod('h2', _h2);
  static TextStyle get h3 => _mod('h3', _h3);
  static TextStyle get body => _mod('body', _body);
  static TextStyle get bodySmall => _mod('bodySmall', _bodySmall);
  static TextStyle get caption => _mod('caption', _caption);
  static TextStyle get button => _mod('button', _button);
  static TextStyle get numberLarge => _mod('numberLarge', _numberLarge);

  static TextStyle _mod(String key, TextStyle base) {
    final style = AmosStyleScope.current;
    if (!identical(_memoStyle, style)) {
      _memoStyle = style;
      _memo.clear();
    }
    final hit = _memo[key];
    if (hit != null) return hit;

    final t = tokensFor(style);
    final out = base.copyWith(
      fontSize:
          base.fontSize == null ? null : base.fontSize! * t.fontScale,
      fontWeight: _shiftWeight(base.fontWeight, t.weightDelta),
      letterSpacing: (base.letterSpacing ?? 0) + t.letterSpacing,
    );
    _memo[key] = out;
    return out;
  }

  /// `delta` is expressed in hundreds of weight, so `+200` takes w400 to w600.
  static FontWeight _shiftWeight(FontWeight? w, int delta) {
    if (delta == 0) return w ?? FontWeight.w400;
    final i = (w ?? FontWeight.w400).index + (delta ~/ 100);
    return FontWeight.values[i.clamp(0, 8).toInt()];
  }
}
