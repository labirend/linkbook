import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/settings_model.dart';
import '../core/theme/app_theme.dart';
import '../core/localization/app_strings.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsModel _settings = SettingsModel(viewMode: ViewMode.list);
  SharedPreferences? _prefs;
  bool _isInitialized = false;

  SettingsModel get settings => _settings;
  bool get isInitialized => _isInitialized;
  
  ThemeData get currentTheme => AppThemeData.getTheme(_settings.theme);
  String get languageCode => _settings.language == AppLanguage.tr ? 'tr' : 'en';

  String tr(String key) => AppStrings.get(key, languageCode);

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _loadSettings();
    } catch (e) {
      debugPrint('Settings init failed: $e');
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    final themeIndex = _prefs?.getInt('theme') ?? 0;
    final languageIndex = _prefs?.getInt('language') ?? 0;
    // Force List View
    const viewModeIndex = 0; // ViewMode.list
    final browserModeIndex = _prefs?.getInt('browserMode') ?? 1;
    final pinEnabled = _prefs?.getBool('pinEnabled') ?? false;
    final pinCode = _prefs?.getString('pinCode');

    _settings = SettingsModel(
      theme: AppTheme.values[themeIndex],
      language: AppLanguage.values[languageIndex],
      viewMode: ViewMode.values[viewModeIndex],
      browserMode: BrowserMode.values[browserModeIndex],
      pinEnabled: pinEnabled,
      pinCode: pinCode,
    );
  }

  Future<void> setTheme(AppTheme theme) async {
    _settings = _settings.copyWith(theme: theme);
    await _prefs?.setInt('theme', theme.index);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    _settings = _settings.copyWith(language: language);
    await _prefs?.setInt('language', language.index);
    notifyListeners();
  }

  // setViewMode removed to enforce list view

  Future<void> setBrowserMode(BrowserMode browserMode) async {
    _settings = _settings.copyWith(browserMode: browserMode);
    await _prefs?.setInt('browserMode', browserMode.index);
    notifyListeners();
  }

  Future<void> setPin(String pin) async {
    _settings = _settings.copyWith(pinEnabled: true, pinCode: pin);
    await _prefs?.setBool('pinEnabled', true);
    await _prefs?.setString('pinCode', pin);
    notifyListeners();
  }

  Future<void> removePin() async {
    _settings = _settings.copyWith(pinEnabled: false, pinCode: null);
    await _prefs?.setBool('pinEnabled', false);
    await _prefs?.remove('pinCode');
    notifyListeners();
  }

  bool verifyPin(String pin) {
    return _settings.pinCode == pin;
  }
}
