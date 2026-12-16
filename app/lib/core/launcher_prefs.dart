import 'dart:convert';

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Icon shapes
// ---------------------------------------------------------------------------

/// The silhouette applied to every app icon in the drawer and on the home
/// screen. This is the single most visible launcher setting, so all five read
/// distinctly at a 44 px size.
enum AmosIconShape {
  rounded,
  circle,
  squircle,
  teardrop,
  none;

  String get fa => switch (this) {
        rounded => 'گرد معمولی',
        circle => 'دایره',
        squircle => 'اسکوئیرکل',
        teardrop => 'قطره',
        none => 'بدون برش',
      };

  String get en => switch (this) {
        rounded => 'Rounded',
        circle => 'Circle',
        squircle => 'Squircle',
        teardrop => 'Teardrop',
        none => 'None',
      };

  /// Corner radius for a square of side [size].
  ///
  /// `none` keeps the icon's own corners (adaptive icons already carry a
  /// safe zone), so it maps to a hard zero only when clipping is needed.
  BorderRadius radiusFor(double size) => switch (this) {
        rounded => BorderRadius.circular(size * .24),
        circle => BorderRadius.circular(size / 2),
        squircle => BorderRadius.circular(size * .34),
        teardrop => BorderRadius.only(
            topLeft: BorderRadius.circular(size * .5).topLeft,
            topRight: BorderRadius.circular(size * .5).topRight,
            bottomRight: BorderRadius.circular(size * .5).bottomRight,
            bottomLeft: BorderRadius.circular(size * .5).bottomLeft,
          ),
        none => BorderRadius.zero,
      };

  static AmosIconShape fromId(String? id) =>
      AmosIconShape.values.firstWhere((s) => s.name == id,
          orElse: () => AmosIconShape.squircle);
}

// ---------------------------------------------------------------------------
// Preferences
// ---------------------------------------------------------------------------

/// Every user-facing knob of the launcher section.
///
/// Persisted as one JSON blob under the `settings` key `launcher_prefs` so
/// adding a field later never needs a migration — unknown keys are ignored
/// and missing keys fall back to the default.
class LauncherPrefs {
  const LauncherPrefs({
    this.gridCols = 4,
    this.iconSize = 46,
    this.shape = AmosIconShape.squircle,
    this.showSuggestions = true,
    this.showAlphabetIndex = true,
    this.categorize = true,
    this.homeColumns = 4,
    this.homeRows = 2,
    this.swipeUpOpensDrawer = true,
    this.showBadges = true,
  });

  /// Columns in the app drawer grid.
  final int gridCols;

  /// Icon edge length in logical pixels.
  final double iconSize;

  /// Icon silhouette.
  final AmosIconShape shape;

  /// Show the "most used" strip above the drawer grid.
  final bool showSuggestions;

  /// Show the A–Z rail down the side of the drawer.
  final bool showAlphabetIndex;

  /// Group the drawer by category instead of one flat alphabetical list.
  final bool categorize;

  /// Shortcut grid on the home screen.
  final int homeColumns;
  final int homeRows;

  /// Swipe up from the home screen opens the drawer.
  final bool swipeUpOpensDrawer;

  /// Draw the unread-notification count over an icon.
  final bool showBadges;

  LauncherPrefs copyWith({
    int? gridCols,
    double? iconSize,
    AmosIconShape? shape,
    bool? showSuggestions,
    bool? showAlphabetIndex,
    bool? categorize,
    int? homeColumns,
    int? homeRows,
    bool? swipeUpOpensDrawer,
    bool? showBadges,
  }) =>
      LauncherPrefs(
        gridCols: gridCols ?? this.gridCols,
        iconSize: iconSize ?? this.iconSize,
        shape: shape ?? this.shape,
        showSuggestions: showSuggestions ?? this.showSuggestions,
        showAlphabetIndex: showAlphabetIndex ?? this.showAlphabetIndex,
        categorize: categorize ?? this.categorize,
        homeColumns: homeColumns ?? this.homeColumns,
        homeRows: homeRows ?? this.homeRows,
        swipeUpOpensDrawer: swipeUpOpensDrawer ?? this.swipeUpOpensDrawer,
        showBadges: showBadges ?? this.showBadges,
      );

  Map<String, Object?> toJson() => {
        'gridCols': gridCols,
        'iconSize': iconSize,
        'shape': shape.name,
        'showSuggestions': showSuggestions,
        'showAlphabetIndex': showAlphabetIndex,
        'categorize': categorize,
        'homeColumns': homeColumns,
        'homeRows': homeRows,
        'swipeUpOpensDrawer': swipeUpOpensDrawer,
        'showBadges': showBadges,
      };

  factory LauncherPrefs.fromJson(Map<String, Object?> j) => LauncherPrefs(
        gridCols: _i(j['gridCols'], 4, min: 3, max: 8),
        iconSize: _d(j['iconSize'], 46, min: 32, max: 72),
        shape: AmosIconShape.fromId(j['shape'] as String?),
        showSuggestions: j['showSuggestions'] as bool? ?? true,
        showAlphabetIndex: j['showAlphabetIndex'] as bool? ?? true,
        categorize: j['categorize'] as bool? ?? true,
        homeColumns: _i(j['homeColumns'], 4, min: 3, max: 6),
        homeRows: _i(j['homeRows'], 2, min: 1, max: 5),
        swipeUpOpensDrawer: j['swipeUpOpensDrawer'] as bool? ?? true,
        showBadges: j['showBadges'] as bool? ?? true,
      );

  static int _i(Object? v, int fallback, {required int min, required int max}) {
    final n = v is num ? v.toInt() : int.tryParse('$v');
    if (n == null) return fallback;
    return n.clamp(min, max).toInt();
  }

  static double _d(Object? v, double fallback,
      {required double min, required double max}) {
    final n = v is num ? v.toDouble() : double.tryParse('$v');
    if (n == null) return fallback;
    return n.clamp(min, max).toDouble();
  }
}

// ---------------------------------------------------------------------------
// Categories
// ---------------------------------------------------------------------------

/// A drawer category. Ordered the way a launcher shows them: the things a
/// person actually opens first come first.
class AppCategory {
  const AppCategory(this.id, this.fa, this.icon);

  final String id;
  final String fa;
  final IconData icon;

  static const social = AppCategory('social', 'شبکه‌های اجتماعی', Icons.people_outline);
  static const games = AppCategory('games', 'بازی‌ها', Icons.sports_esports_outlined);
  static const media = AppCategory('media', 'رسانه و ویدیو', Icons.play_circle_outline);
  static const tools = AppCategory('tools', 'ابزارها', Icons.build_outlined);
  static const productivity = AppCategory('productivity', 'بهره‌وری', Icons.task_alt);
  static const shopping = AppCategory('shopping', 'خرید', Icons.shopping_bag_outlined);
  static const finance = AppCategory('finance', 'مالی و بانک', Icons.account_balance_outlined);
  static const travel = AppCategory('travel', 'سفر و نقشه', Icons.flight_outlined);
  static const health = AppCategory('health', 'سلامت و ورزش', Icons.favorite_outline);
  static const learning = AppCategory('learning', 'آموزش', Icons.menu_book_outlined);
  static const dev = AppCategory('dev', 'توسعه', Icons.code_outlined);
  static const system = AppCategory('system', 'سیستم', Icons.settings_suggest_outlined);
  static const other = AppCategory('other', 'سایر', Icons.apps);

  /// Display order — `other` always sinks to the end.
  static const all = <AppCategory>[
    social,
    productivity,
    media,
    finance,
    shopping,
    travel,
    health,
    learning,
    games,
    tools,
    dev,
    system,
    other,
  ];

  static AppCategory byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => other);
}

/// Classifies an installed app from its label and package name.
///
/// A real launcher uses a trained model over the whole APK; this is an honest
/// keyword heuristic over the two strings the platform already gives us. It
/// is deliberately package-first (a package name is a far stronger signal
/// than a display label, which may be localised or stylised) and it never
/// claims to be perfect — anything unmatched lands in `other`.
String categoryForApp(String label, String packageName) {
  final pkg = packageName.toLowerCase();
  final name = label.toLowerCase();

  bool hasAny(List<String> needles) =>
      needles.any((n) => pkg.contains(n) || name.contains(n));

  // --- games come before everything: a game's package is unmistakable.
  if (hasAny(const [
    '.game', 'games', 'game.', 'play.', 'puzzle', 'race', 'rpg',
    'minecraft', 'clash', 'candy', 'angry', 'roblox', 'fortnite',
    'chess', 'sudoku', 'solitaire', 'quiz', 'trivia',
  ])) {
    return AppCategory.games.id;
  }

  // --- social / messaging
  if (hasAny(const [
    'whatsapp', 'telegram', 'instagram', 'facebook', 'twitter', 'x.com',
    'snapchat', 'tiktok', 'linkedin', 'reddit', 'discord', 'skype',
    'imessage', 'signal', 'viber', 'line.', 'wechat', 'social',
    'messenger', 'pinterest', 'tumblr', 'threads', ' bluesky',
  ])) {
    return AppCategory.social.id;
  }

  // --- media / video / music
  if (hasAny(const [
    'youtube', 'netflix', 'spotify', 'music', 'video', 'player',
    'vlc', 'podcast', 'soundcloud', 'deezer', 'hulu', 'disney',
    'prime.video', 'camera', 'gallery', 'photos', 'editor',
    'netflix', 'twitch', 'radio',
  ])) {
    return AppCategory.media.id;
  }

  // --- finance / banking
  if (hasAny(const [
    'bank', 'wallet', 'paypal', 'venmo', 'revolut', 'coinbase',
    'crypto', 'trading', 'broker', 'invest', 'budget', 'expense',
    'pay.', 'payment', 'mban', 'bankmellat', 'sepah', 'saman',
    'digipay', 'idpay', 'zarinpal',
  ])) {
    return AppCategory.finance.id;
  }

  // --- shopping
  if (hasAny(const [
    'shop', 'store', 'amazon', 'ebay', 'aliexpress', 'temu',
    'digikala', 'snappmarket', 'trendyol', 'market', 'buy',
    'cart', 'grocery', 'foodpanda', 'doordash', 'ubereats',
    'snapp', 'rideshare',
  ])) {
    return AppCategory.shopping.id;
  }

  // --- travel / maps
  if (hasAny(const [
    'maps', 'map.', 'google.maps', 'waze', 'uber', 'lyft', 'airbnb',
    'booking', 'flight', 'train', 'metro', 'transit', 'travel',
    'hotel', 'trip', 'iranian', 'snapp.trip',
  ])) {
    return AppCategory.travel.id;
  }

  // --- health / fitness
  if (hasAny(const [
    'health', 'fitness', 'workout', 'run', 'strava', 'myfitnesspal',
    'calm', 'meditat', 'sleep', 'water', 'yoga', 'gym', 'step',
    'fitbit', 'healthconnect',
  ])) {
    return AppCategory.health.id;
  }

  // --- learning
  if (hasAny(const [
    'learn', 'course', 'udemy', 'coursera', 'duolingo', 'khan',
    'wikipedia', 'dictionary', 'translate', 'dictionary', 'school',
    'classroom', 'quizlet', 'anatomy', 'book', 'reader', 'kindle',
  ])) {
    return AppCategory.learning.id;
  }

  // --- productivity
  if (hasAny(const [
    'calendar', 'mail', 'gmail', 'outlook', 'notes', 'keep',
    'todo', 'task', 'docs', 'sheet', 'slides', 'office',
    'notion', 'evernote', 'slack', 'zoom', 'meet', 'trello',
    'asana', 'drive', 'dropbox', 'onedrive', 'signal.',
    'calculator', 'clock', 'alarm', 'reminder',
  ])) {
    return AppCategory.productivity.id;
  }

  // --- development
  if (hasAny(const [
    'github', 'gitlab', 'stackoverflow', 'termux', 'adb',
    'developer', 'androidstudio', 'vscode', 'docker', '.ide',
  ])) {
    return AppCategory.dev.id;
  }

  // --- tools (utilities, file managers, downloaders)
  if (hasAny(const [
    'file', 'manager', 'cleaner', 'optimizer', 'backup', 'vpn',
    'flashlight', 'scanner', 'qr', 'downloader', 'transfer',
    'share', 'archiver', 'remote', 'keyboard', 'launcher',
    'utility', 'toolbox',
  ])) {
    return AppCategory.tools.id;
  }

  // --- system: anything shipped by the vendor or by Android itself
  // Vendor and AOSP packages. Google's own apps are excluded when they are
  // clearly user-facing (`com.google.android.apps.*` is Gmail, Maps, Photos…)
  // so they land in a useful category instead of hiding under "system".
  const systemPrefixes = [
    'com.android.',
    'com.sec.',
    'com.huawei.',
    'com.miui.',
    'com.oneplus.',
    'org.lineageos.',
    'com.google.android.packageinstaller',
    'com.google.android.permissioncontroller',
    'com.google.android.gms',
    'com.google.android.gsf',
  ];
  if (systemPrefixes.any(pkg.startsWith) && !pkg.contains('.apps.')) {
    return AppCategory.system.id;
  }

  return AppCategory.other.id;
}

// ---------------------------------------------------------------------------
// Home-screen folders
// ---------------------------------------------------------------------------

/// A named group of app shortcuts on the home screen.
class AppFolder {
  const AppFolder({required this.name, required this.packages});

  final String name;
  final List<String> packages;

  Map<String, Object?> toJson() =>
      {'name': name, 'packages': List<String>.from(packages)};

  factory AppFolder.fromJson(Map<String, Object?> j) => AppFolder(
        name: (j['name'] as String?) ?? '',
        packages: (j['packages'] as List?)?.cast<String>() ?? const [],
      );
}

/// Decodes a JSON list of folders; anything malformed is dropped rather than
/// allowed to take the whole home screen down with it.
List<AppFolder> decodeFolders(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, Object?>>()
        .map(AppFolder.fromJson)
        .where((f) => f.name.isNotEmpty && f.packages.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

String encodeFolders(List<AppFolder> folders) =>
    jsonEncode([for (final f in folders) f.toJson()]);
