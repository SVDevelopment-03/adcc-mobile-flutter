import 'package:intl/intl.dart';

String formatIsoDateForDisplay(String? iso, {String format = 'MMM dd, yyyy'}) {
  if (iso == null || iso.isEmpty) return '';
  try {
    final dateTime = DateTime.parse(iso);
    return DateFormat(format).format(dateTime);
  } catch (_) {
    if (iso.contains('T')) return iso.split('T')[0];
    return iso;
  }
}

/// "18:00" / "18:00:00" -> "6:00 PM" (12-hour clock). Anything that isn't an
/// HH:mm time (e.g. "TBA", or already "6:00 PM") is returned unchanged.
String formatTime12h(String? raw) {
  final s = raw?.trim() ?? '';
  final m = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(s);
  if (m == null) return s;
  final h = int.parse(m.group(1)!);
  final min = int.parse(m.group(2)!);
  if (h > 23 || min > 59) return s;
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  return '$hour12:${m.group(2)} ${h < 12 ? 'AM' : 'PM'}';
}

/// "16:00" + "20:00" -> "4:00 PM – 8:00 PM"; just the start when there is no
/// end time.
String formatTimeRange12h(String? start, String? end) {
  final from = formatTime12h(start);
  final to = formatTime12h(end);
  if (from.isEmpty) return to;
  if (to.isEmpty || to == from) return from;
  return '$from – $to';
}
