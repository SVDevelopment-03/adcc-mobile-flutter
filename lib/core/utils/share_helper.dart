import 'dart:convert';
import 'dart:io';

import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// What an event share needs. Build it from whichever event model a screen has.
class EventShareInfo {
  final String id;
  final String? slug;
  final String title;

  /// ISO date (e.g. "2026-12-15T00:00:00.000Z"); other text is shown as is.
  final String? date;

  /// "17:00" or "5:00 PM".
  final String? startTime;
  final String? endTime;

  /// http(s) URL or a base64 data URI. Asset paths are ignored.
  final String? imageUrl;

  const EventShareInfo({
    required this.id,
    required this.title,
    this.slug,
    this.date,
    this.startTime,
    this.endTime,
    this.imageUrl,
  });
}

class ShareHelper {
  static const String _appScheme = 'adcc://';
  // The public website; its detail pages open in any browser.
  static const String _appWeb = 'https://adcyclingclub.ae';

  static void share(
    BuildContext context,
    String text, {
    String? subject,
  }) {
    final renderObject = context.findRenderObject();
    final box = renderObject is RenderBox ? renderObject : null;
    final positionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : const Rect.fromLTWH(0, 0, 1, 1);

    Share.share(
      text,
      subject: subject,
      sharePositionOrigin: positionOrigin,
    );
  }

  static String _deepLink(String path) {
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    return '$_appScheme$normalized';
  }

  static String _webLink(String path) => '$_appWeb$path';

  // ─── Event sharing: image + caption (same format as the website) ──────────

  static Rect _shareOrigin(BuildContext context) {
    final renderObject = context.findRenderObject();
    final box = renderObject is RenderBox ? renderObject : null;
    return box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : const Rect.fromLTWH(0, 0, 1, 1);
  }

  static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  /// Latin digits in both languages, like the website (24 ديسمبر 2026).
  static String _latinDigits(String value) => value.replaceAllMapped(
        RegExp('[$_arabicDigits]'),
        (m) => _arabicDigits.indexOf(m.group(0)!).toString(),
      );

  static String _formatShareDate(String? raw, String lang) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return '';
    final parsed = DateTime.tryParse(value);
    // Unparseable text is shown as typed, but placeholders like "—" or "TBD" are dropped.
    if (parsed == null) return value.contains(RegExp(r'\d')) ? value : '';
    try {
      // Arabic uses the Arabic comma (الثلاثاء، 15 ديسمبر 2026), like the website.
      final pattern = lang == 'ar' ? 'EEEE، d MMMM y' : 'EEEE, d MMMM y';
      return _latinDigits(DateFormat(pattern, lang).format(parsed.toLocal()));
    } catch (_) {
      return DateFormat('EEEE, d MMMM y').format(parsed.toLocal());
    }
  }

  /// "17:00" / "5:00 PM" -> "5:00 pm" (English) or "5:00 م" (Arabic).
  static String _formatShareTime(String? raw, String lang) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return '';
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(value);
    if (match == null) return value.contains(RegExp(r'\d')) ? value : '';
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final lower = value.toLowerCase();
    final isPm = lower.contains('pm') || value.contains('م');
    final isAm = lower.contains('am') || value.contains('ص');
    if (isPm && hour < 12) hour += 12;
    if (isAm && hour == 12) hour = 0;
    final time = DateTime(2000, 1, 1, hour, minute);
    try {
      final text = DateFormat('h:mm a', lang).format(time);
      return lang == 'ar' ? _latinDigits(text) : text.toLowerCase();
    } catch (_) {
      return DateFormat('h:mm a').format(time).toLowerCase();
    }
  }

  static String eventLink(EventShareInfo info) {
    final key = (info.slug?.trim().isNotEmpty ?? false) ? info.slug!.trim() : info.id;
    return _webLink('/events/${Uri.encodeComponent(key)}');
  }

  /// The caption sent with the event image.
  static String eventShareText(
      EventShareInfo info, AppLocalizations l10n, String lang) {
    final date = _formatShareDate(info.date, lang);
    final start = _formatShareTime(info.startTime, lang);
    final end = _formatShareTime(info.endTime, lang);
    final time = start.isNotEmpty && end.isNotEmpty ? '$start – $end' : start;

    final lines = <String>['*${info.title.trim()}*', ''];
    if (date.isNotEmpty) lines.add('${l10n.share_event_date_label} $date');
    if (time.isNotEmpty) lines.add('${l10n.share_event_time_label} $time');
    if (date.isNotEmpty || time.isNotEmpty) lines.add('');
    lines
      ..add(l10n.share_event_details_link)
      ..add(eventLink(info));
    return lines.join('\n');
  }

  /// The event image as a file the share sheet can attach. Uses the app's
  /// image cache, so pictures already on screen aren't downloaded again.
  static Future<XFile?> _eventImageFile(String? imageUrl) async {
    final url = imageUrl?.trim() ?? '';
    if (url.isEmpty) return null;
    try {
      if (url.startsWith('data:image/')) {
        final comma = url.indexOf(',');
        if (comma < 0) return null;
        final mime = url.substring(5, url.indexOf(';'));
        final ext = mime.split('/').last.replaceAll('jpeg', 'jpg');
        final file = File(
            '${Directory.systemTemp.path}/adcc_event_${DateTime.now().millisecondsSinceEpoch}.$ext');
        await file.writeAsBytes(base64Decode(url.substring(comma + 1)));
        return XFile(file.path, mimeType: mime);
      }
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        return null; // bundled placeholder asset: share without a picture
      }
      final file = await DefaultCacheManager()
          .getSingleFile(url)
          .timeout(const Duration(seconds: 12));
      final lower = file.path.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      return XFile(file.path, mimeType: mime);
    } catch (_) {
      return null; // share the caption without the picture
    }
  }

  /// Shares the event image with the caption (title, date, time, link) via the
  /// system share sheet: WhatsApp, Instagram, Messages, ...
  static Future<void> shareEvent(BuildContext context, EventShareInfo info) async {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    final origin = _shareOrigin(context);
    final text = eventShareText(info, l10n, lang);
    final subject = info.title.trim().isNotEmpty ? info.title.trim() : l10n.share_event_subject;

    final image = await _eventImageFile(info.imageUrl);
    if (image != null) {
      await Share.shareXFiles(
        [image],
        text: text,
        subject: subject,
        sharePositionOrigin: origin,
      );
      return;
    }
    await Share.share(text, subject: subject, sharePositionOrigin: origin);
  }

  static String event(String title, String id, AppLocalizations l10n) {
    final path = '/events/details/$id';
    return l10n.share_event_body(
        title, _deepLink(path), _webLink('/events/$id'));
  }

  static String challenge(String title, String id, AppLocalizations l10n) {
    final path = '/challenges/details/$id';
    return l10n.share_challenge_body(
        title, _deepLink(path), _webLink('/challenges/$id'));
  }

  static String route(String title, String id, AppLocalizations l10n) {
    final path = '/routes/details/$id';
    return l10n.share_route_body(
        title, _deepLink(path), _webLink('/tracks/$id'));
  }

  static String community(String title, String id, AppLocalizations l10n) {
    final path = '/communities/details/$id';
    return l10n.share_community_body(
        title, _deepLink(path), _webLink('/communities/$id'));
  }

  static String achievements(AppLocalizations l10n) {
    return l10n.share_achievements_body('$_appWeb/');
  }

  static String ride(AppLocalizations l10n) {
    return l10n.share_ride_body('$_appWeb/');
  }
}
