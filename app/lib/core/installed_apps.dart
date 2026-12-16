import 'dart:convert';

import 'package:flutter/services.dart';

/// Entry for one installed application reported by the platform channel.
class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    this.iconPng,
    this.isLaunchable = true,
  });

  final String packageName;
  final String label;
  final Uint8List? iconPng;
  final bool isLaunchable;

  factory InstalledApp.fromMap(Map<String, Object?> m) => InstalledApp(
        packageName: (m['packageName'] as String?) ?? '',
        label: (m['label'] as String?) ?? '',
        iconPng: m['icon'] is String
            ? (m['icon'] as String).isEmpty
                ? null
                : _decode(m['icon'] as String)
            : null,
        isLaunchable: (m['launchable'] as bool?) ?? true,
      );

  static Uint8List? _decode(String b64) {
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }
}

/// Bridge to the Android platform channel that queries and launches real
/// installed applications. On Windows there is no equivalent API, so the
/// drawer honestly reports that.
class AppDrawerController {
  AppDrawerController._();

  static const MethodChannel _channel =
      MethodChannel('com.amiros.amir_os/apps');

  static Future<bool> get isSupported async {
    try {
      final r = await _channel.invokeMethod<bool>('isSupported');
      return r ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<List<InstalledApp>> loadApps() async {
    try {
      final r = await _channel.invokeMethod<List<Object?>>('getInstalledApps');
      if (r == null) return [];
      return r
          .whereType<Map<Object?, Object?>>()
          .map((e) => InstalledApp.fromMap(Map<String, Object?>.from(e)))
          .where((a) => a.packageName.isNotEmpty && a.label.isNotEmpty)
          .toList()
        ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  static Future<bool> launch(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('launchApp', packageName) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens the system "App info" screen for [packageName].
  static Future<bool> openAppInfo(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('openAppInfo', packageName) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Asks Android to show its uninstall confirmation for [packageName].
  static Future<bool> uninstallApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('uninstallApp', packageName) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> openHomeSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openHomeSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openDefaultLauncherSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openDefaultLauncherSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isDefaultLauncher() async {
    try {
      return await _channel.invokeMethod<bool>('isDefaultLauncher') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Icon cache so the drawer does not re-decode PNGs on every build.
  static final Map<String, Uint8List> iconCache = {};
}
