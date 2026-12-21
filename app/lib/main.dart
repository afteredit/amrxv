import 'package:flutter/material.dart';

void main() => runApp(const SeedApp());

/// The blank canvas.
///
/// This exists so the pipeline has something to analyse, test and package —
/// an APK and a Windows EXE out of an otherwise empty idea. Everything the
/// product eventually becomes is built on top of it.
class SeedApp extends StatelessWidget {
  const SeedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AMIR OS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true),
      home: const SeedHome(),
    );
  }
}

class SeedHome extends StatelessWidget {
  const SeedHome({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(''),
      ),
    );
  }
}
