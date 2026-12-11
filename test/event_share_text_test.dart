import 'package:adcc/core/utils/share_helper.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  const info = EventShareInfo(
    id: '6a33b48c72d3acc0d0000000',
    slug: 'uae-nationals-cycling-race-2026',
    title: 'UAE Nationals Cycling Race 2026',
    date: '2026-12-15T08:00:00.000Z',
    startTime: '17:00',
    endTime: '20:00',
  );

  test('English caption matches the website format', () {
    final text = ShareHelper.eventShareText(
        info, lookupAppLocalizations(const Locale('en')), 'en');
    expect(
      text,
      '*UAE Nationals Cycling Race 2026*\n'
      '\n'
      'Date: Tuesday, 15 December 2026\n'
      'Time: 5:00 pm – 8:00 pm\n'
      '\n'
      'Event details & registration:\n'
      'https://adcyclingclub.ae/events/uae-nationals-cycling-race-2026',
    );
  });

  test('Arabic caption uses Arabic labels with Latin digits', () {
    final text = ShareHelper.eventShareText(
        info, lookupAppLocalizations(const Locale('ar')), 'ar');
    expect(text, contains('التاريخ: الثلاثاء، 15 ديسمبر 2026'));
    expect(text, contains('الوقت: 5:00 م – 8:00 م'));
    expect(text, contains('تفاصيل الفعالية والتسجيل:'));
  });

  test('placeholders are left out and the id is used without a slug', () {
    const partial = EventShareInfo(
      id: 'abc123',
      title: 'Ride',
      date: '—',
      startTime: '5:30 PM',
    );
    final text = ShareHelper.eventShareText(
        partial, lookupAppLocalizations(const Locale('en')), 'en');
    expect(text, isNot(contains('Date:')));
    expect(text, contains('Time: 5:30 pm'));
    expect(text, endsWith('https://adcyclingclub.ae/events/abc123'));
  });
}
