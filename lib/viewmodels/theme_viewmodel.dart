import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/storage_service.dart';

class ThemeViewModel extends ChangeNotifier {
  final StorageService _storageService;
  bool _isDarkMode = false;

  ThemeViewModel(this._storageService);

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> loadTheme() async {
    _isDarkMode = await _storageService.getIsDarkMode(defaultValue: false);
    AppTheme.isDark = _isDarkMode;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    AppTheme.isDark = value;
    notifyListeners();
    await _storageService.setIsDarkMode(value);
  }

  Future<void> toggleTheme() => setDarkMode(!_isDarkMode);
}
