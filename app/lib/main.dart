import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'state/app_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF0B0B0C),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF141416),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  AppGraph? graph;
  try {
    graph = await buildAppGraph();
  } catch (e, st) {
    debugPrint('[amir_os] bootstrap failed: $e\n$st');
  }

  if (graph == null) {
    runApp(const _BootstrapErrorApp());
    return;
  }

  runApp(AmirOsApp(graph: graph));
}

class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0B0B0C),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFD32F2F), size: 40),
                const SizedBox(height: 16),
                const Text(
                  'خطا در راه‌اندازی AMIR OS',
                  style: TextStyle(
                    color: Color(0xFFEDE9E3),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'دیتابیس محلی قابل باز نشدن. لطفاً برنامه را دوباره اجرا کنید.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF9A9AA0),
                    fontSize: 13,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => main(),
                  child: const Text('تلاش مجدد'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
