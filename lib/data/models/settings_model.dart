enum AppTheme { blue, purple, red, black, white }
enum AppLanguage { tr, en }
enum ViewMode { list, grid }
enum BrowserMode { inApp, external }

class SettingsModel {
  final AppTheme theme;
  final AppLanguage language;
  final ViewMode viewMode;
  final BrowserMode browserMode;
  final bool pinEnabled;
  final String? pinCode;

  SettingsModel({
    this.theme = AppTheme.blue,
    this.language = AppLanguage.tr,
    this.viewMode = ViewMode.list,
    this.browserMode = BrowserMode.external,
    this.pinEnabled = false,
    this.pinCode,
  });

  SettingsModel copyWith({
    AppTheme? theme,
    AppLanguage? language,
    ViewMode? viewMode,
    BrowserMode? browserMode,
    bool? pinEnabled,
    String? pinCode,
  }) {
    return SettingsModel(
      theme: theme ?? this.theme,
      language: language ?? this.language,
      viewMode: viewMode ?? this.viewMode,
      browserMode: browserMode ?? this.browserMode,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      pinCode: pinCode ?? this.pinCode,
    );
  }
}
