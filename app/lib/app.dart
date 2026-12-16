import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'core/secure_store.dart';
import 'core/theme_style.dart';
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
      builder: (context) {
        // The style lives in DataStore so it survives restarts and notifies
        // every listener on change. Mirror it here — before any descendant
        // builds — so context-free helpers (`AmosGlass.box`) follow too.
        final style = AppScope.of(context).data.themeStyle;
        AmosStyleScope.current = style;
        return AmosStyleScope(
          style: style,
          child: const _MaterialApp(),
        );
      },
    );
  }
}

class _MaterialApp extends StatelessWidget {
  const _MaterialApp();

  @override
  Widget build(BuildContext context) {
    // The style chosen in Settings drives ThemeData itself, so the whole
    // app — not just its borders — repaints when it changes.
    final style = AmosStyleScope.of(context);
    return MaterialApp(
      title: 'AMIR OS',
      debugShowCheckedModeBanner: false,
      theme: buildAmosTheme(style),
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

/// Chooses the launcher shell on Android and the desktop shell elsewhere,
/// behind the optional PIN lock.
class _RootShell extends StatefulWidget {
  const _RootShell();

  @override
  State<_RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<_RootShell> {
  /// `null` while the stored PIN is being read.
  bool? _unlocked;
  String _error = '';
  final _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _readPin();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _readPin() async {
    final locked = await SecureStore.hasPin();
    if (!mounted) return;
    setState(() => _unlocked = !locked);
  }

  Future<void> _unlock() async {
    final ok = await SecureStore.verifyPin(_pinCtrl.text);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _unlocked = true;
        _error = '';
      });
      _pinCtrl.clear();
    } else {
      setState(() => _error = 'رمز نادرست است');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked == null) {
      return const ColoredBox(
        color: AmosColors.background,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_unlocked!) return _lockGate();
    return _pickShell();
  }

  Widget _pickShell() {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.android) return const AndroidHomeShell();

    final width = MediaQuery.sizeOf(context).width;
    if (width >= 900) return const DesktopShell();
    return const CompactShell();
  }

  Widget _lockGate() {
    return ColoredBox(
      color: AmosColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.all(AmosSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock_outline,
                    size: 34, color: AmosColors.primary),
                const SizedBox(height: AmosSpacing.md),
                Text(
                  'AMIR OS قفل شده',
                  textAlign: TextAlign.center,
                  style: AmosType.h2,
                ),
                const SizedBox(height: AmosSpacing.sm),
                Text(
                  'برای ادامه رمز برنامه را وارد کنید.',
                  textAlign: TextAlign.center,
                  style: AmosType.bodySmall,
                ),
                const SizedBox(height: AmosSpacing.lg),
                TextField(
                  controller: _pinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _unlock(),
                  textAlign: TextAlign.center,
                  style: AmosType.h2.copyWith(letterSpacing: 6),
                  decoration: InputDecoration(
                    hintText: '••••',
                    errorText: _error.isEmpty ? null : _error,
                  ),
                ),
                const SizedBox(height: AmosSpacing.md),
                ElevatedButton(
                  onPressed: _unlock,
                  child: const Text('باز کردن'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Re-exported so `main.dart` and tests can build the same theme.
ThemeData amosTheme([AmosThemeStyle style = AmosThemeStyle.glassmorphism]) =>
    buildAmosTheme(style);

/// AMIR OS brand colors (re-export for convenience).
typedef AmosPalette = AmosColors;
