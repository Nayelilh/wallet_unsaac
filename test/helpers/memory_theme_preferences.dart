import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';

class MemoryThemePreferences implements ThemePreferences {
  ThemeMode? _mode;

  @override
  Future<ThemeMode?> readMode() async => _mode;

  @override
  Future<void> writeMode(ThemeMode mode) async => _mode = mode;
}
