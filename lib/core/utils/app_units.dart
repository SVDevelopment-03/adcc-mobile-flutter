/// Locale-aware unit words (km, days, hrs, min) for display strings.
///
/// [isArabic] is kept in sync with the app locale by MaterialApp.builder in
/// main.dart, so model and helper code without a BuildContext can use it.
class AppUnits {
  AppUnits._();

  static bool isArabic = false;

  static String get km => isArabic ? 'كم' : 'km';

  /// `12 km` / `12 كم`.
  static String withKm(Object? value) => '${value ?? 0} $km';

  /// `3 Days` / `3 أيام`.
  static String days(Object? value) =>
      isArabic ? '${value ?? 0} أيام' : '${value ?? 0} Days';

  static final _km = RegExp(r'\bkms?\b', caseSensitive: false);
  static final _days = RegExp(r'\bdays\b', caseSensitive: false);
  static final _day = RegExp(r'\bday\b', caseSensitive: false);
  static final _hrs = RegExp(r'\b(hrs?|hours?)\b', caseSensitive: false);
  static final _min = RegExp(r'\b(mins?|minutes?)\b', caseSensitive: false);
  static final _rides = RegExp(r'\brides\b', caseSensitive: false);

  /// Swaps English unit words inside [text] for Arabic ones when the app is
  /// in Arabic; returns [text] unchanged otherwise.
  static String localize(String text) {
    if (!isArabic || text.isEmpty) return text;
    return text
        .replaceAll(_km, 'كم')
        .replaceAll(_days, 'أيام')
        .replaceAll(_day, 'يوم')
        .replaceAll(_hrs, 'ساعة')
        .replaceAll(_min, 'دقيقة')
        .replaceAll(_rides, 'رحلات');
  }
}
