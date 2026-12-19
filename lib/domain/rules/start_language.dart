/// The app's two languages.
enum AppLanguage {
  english('en', 'English'),
  arabic('ar', 'العربية');

  /// As in `?lang=` and in what is saved on the device.
  final String code;

  /// What its own speakers call it, the same in every language.
  final String ownName;
  const AppLanguage(this.code, this.ownName);

  static AppLanguage? fromCode(String? code) => switch (code) {
    'en' => english,
    'ar' => arabic,
    _ => null,
  };
}

/// The language the app opens in: the one the address asks for; then the one
/// an address asked for earlier in this visit; then the saved choice; then the
/// device's first language, where anything but Arabic means English.
///
/// Codes that aren't a language of the app count as nothing.
AppLanguage startLanguage({String? address, String? visit, String? saved, required String device}) =>
    AppLanguage.fromCode(address) ??
    AppLanguage.fromCode(visit) ??
    AppLanguage.fromCode(saved) ??
    (RegExp(r'^ar([-_]|$)', caseSensitive: false).hasMatch(device) ? AppLanguage.arabic : AppLanguage.english);
