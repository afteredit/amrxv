import 'package:flutter/material.dart';

/// AMIR OS design tokens — the single source of truth for the visual identity.
///
/// Charcoal black + aggressive deep red + bone white. Flat, geometric,
/// industrial. No glassmorphism, no neumorphism, no artificial glow.
class AmosColors {
  AmosColors._();

  // Core palette
  static const Color background = Color(0xFF0B0B0C); // Charcoal Black
  static const Color surface = Color(0xFF141416); // Deep Dark Gray
  static const Color surfaceRaised = Color(0xFF1C1C1F);
  static const Color surfaceHover = Color(0xFF232326);
  static const Color border = Color(0xFF2B2B2F);
  static const Color borderStrong = Color(0xFF3A3A40);

  // Identity
  static const Color primary = Color(0xFFD32F2F); // Aggressive Deep Red
  static const Color primaryDark = Color(0xFFB71C1C);
  static const Color primarySoft = Color(0xFF3A1416);

  // Text
  static const Color boneWhite = Color(0xFFEDE9E3); // Secondary / text
  static const Color textPrimary = Color(0xFFEDE9E3);
  static const Color textSecondary = Color(0xFF9A9AA0); // Steel Gray
  static const Color textMuted = Color(0xFF6B6B72);
  static const Color textOnPrimary = Color(0xFFFDFBFA);

  // Status — controlled, limited use
  static const Color success = Color(0xFF3E8E5A);
  static const Color warning = Color(0xFFD9822B);
  static const Color error = Color(0xFFCF3A3A);
  static const Color info = Color(0xFF8A8F98);

  // Chart series
  static const List<Color> chartSeries = [
    primary,
    Color(0xFF7A8A99),
    Color(0xFFB8A47E),
    Color(0xFF5C7A6B),
    Color(0xFF8B6F8E),
  ];
}

/// Spacing scale (4pt grid).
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

/// Radius: sharp and slightly angular — small radii only.
class AmosRadius {
  AmosRadius._();

  static const double sm = 2;
  static const double md = 4;
  static const double lg = 6;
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
