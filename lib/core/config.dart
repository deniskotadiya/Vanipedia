class AppConfig {
  AppConfig._();

  static const siteBase = 'https://vanipedia.org';
  static const apiUrl = '$siteBase/w/api.php';

  /// Identify your app and give a real contact (good API etiquette).
  /// Replace CHANGE_ME before publishing to app stores.
  static const userAgent =
      'VanipediaApp/0.2 (unofficial reader; contact: CHANGE_ME@example.com)';

  static const cacheMaxAge = Duration(hours: 24);
  static const donateUrl = '$siteBase/wiki/Donations';
  static const contactUrl = '$siteBase/contact.php';
}
