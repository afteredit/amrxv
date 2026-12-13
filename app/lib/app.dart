import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'core/theme.dart';
import 'state/app_scope.dart';
import 'ui/shell/compact_shell.dart';
import 'ui/shell/desktop_shell.dart';
import 'ui/shell/mobile_home_shell.dart';

/// Root widget: wires the graph into the theme, localization and the
/// platform-appropriate shell.
class AmirOsApp extends StatelessWidget {
  const AmirOsApp({super.key, required this.graph});

  final AppGraph graph;

  @override
  Widget build(BuildContext context) {
    return graph.wrap(
      builder: (context) => const _MaterialApp(),
    );
  }
}

class _MaterialApp extends StatelessWidget {
  const _MaterialApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AMIR OS',
      debugShowCheckedModeBanner: false,
      theme: buildAmosTheme(),
      locale: const Locale('fa'),
      supportedLocales: amosSupportedLocales,
      localizationsDelegates: amosLocalizationsDelegates,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _RootShell(),
    );
  }
}

/// Chooses the launcher shell on Android and the desktop shell elsewhere.
class _RootShell extends StatelessWidget {
  const _RootShell();

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final isAndroid = platform == TargetPlatform.android;

    if (isAndroid) {
      return const AndroidHomeShell();
    }

    final width = MediaQuery.sizeOf(context).width;
    if (width >= 900) {
      return const DesktopShell();
    }
    return const CompactShell();
  }
}

/// Re-exported so `main.dart` and tests can build the same theme.
ThemeData amosTheme() => buildAmosTheme();

/// AMIR OS brand colors (re-export for convenience).
typedef AmosPalette = AmosColors;
