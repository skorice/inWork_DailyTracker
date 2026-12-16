import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:launch_at_startup/launch_at_startup.dart';

class StartupService {
  StartupService._();

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static void initialize() {
    if (!isSupported) return;

    launchAtStartup.setup(
      appName: 'DailyTracker',
      appPath: Platform.resolvedExecutable,
      // Должно совпадать с identity_name в msix_config.
      packageName: 'com.example.dailytracker',
    );
  }

  static Future<bool> isEnabled() async {
    if (!isSupported) return false;
    return launchAtStartup.isEnabled();
  }

  static Future<void> setEnabled(bool enabled) async {
    if (!isSupported) {
      throw UnsupportedError('Автозапуск доступен только в Windows.');
    }

    if (enabled) {
      await launchAtStartup.enable();
    } else {
      await launchAtStartup.disable();
    }
  }
}
