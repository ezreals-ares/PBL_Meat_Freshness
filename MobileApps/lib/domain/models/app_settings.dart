/// Preferensi tampilan aplikasi: mode tema & bahasa antarmuka.
///
/// Entity ini murni Dart (tanpa import `flutter`/`dio`/`sqflite`) sehingga
/// aman dipakai lintas layer.
enum AppThemeMode { light, dark }

/// Bahasa antarmuka yang didukung aplikasi.
enum AppLocale { id, en }

/// Kodec string stabil untuk persistensi JSON (`'light'`/`'dark'`, `'id'`/`'en'`).
class AppSettingsCodec {
  const AppSettingsCodec._();

  static AppThemeMode parseThemeMode(Object? raw) {
    final value = raw is String ? raw.trim().toLowerCase() : '';
    return value == 'dark' ? AppThemeMode.dark : AppThemeMode.light;
  }

  static AppLocale parseLocale(Object? raw) {
    final value = raw is String ? raw.trim().toLowerCase() : '';
    return value == 'en' ? AppLocale.en : AppLocale.id;
  }

  static String encodeThemeMode(AppThemeMode mode) =>
      mode == AppThemeMode.dark ? 'dark' : 'light';

  static String encodeLocale(AppLocale locale) =>
      locale == AppLocale.en ? 'en' : 'id';
}

/// Konfigurasi tampilan aplikasi (mode tema gelap/terang & bahasa antarmuka).
///
/// Default sengaja **terang** dan **Indonesia** agar seluruh perilaku lama
/// (termasuk 182 test lama) tetap identik tanpa regresi.
class AppSettings {
  final AppThemeMode themeMode;
  final AppLocale locale;

  const AppSettings({
    this.themeMode = AppThemeMode.light,
    this.locale = AppLocale.id,
  });

  bool get isDarkMode => themeMode == AppThemeMode.dark;
  bool get isEnglish => locale == AppLocale.en;

  AppSettings copyWith({AppThemeMode? themeMode, AppLocale? locale}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': AppSettingsCodec.encodeThemeMode(themeMode),
      'locale': AppSettingsCodec.encodeLocale(locale),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: AppSettingsCodec.parseThemeMode(json['themeMode']),
      locale: AppSettingsCodec.parseLocale(json['locale']),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.themeMode == themeMode &&
        other.locale == locale;
  }

  @override
  int get hashCode => Object.hash(themeMode, locale);

  @override
  String toString() =>
      'AppSettings(themeMode: $themeMode, locale: $locale)';
}
