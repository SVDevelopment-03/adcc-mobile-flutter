import 'package:adcc/l10n/app_localizations.dart';

/// Why an event takes no registrations: a short title (button / card heading)
/// and a sentence for the rider. Mirrors the website and the backend messages.
class RegistrationClosedReason {
  final String title;
  final String message;
  const RegistrationClosedReason(this.title, this.message);
}

/// The reason registration is unavailable, or null when the event takes
/// registrations. [isClosed] is the model's isRegistrationClosed (status or
/// past date).
RegistrationClosedReason? registrationClosedReason(
  AppLocalizations l, {
  required String? status,
  required String? eventDate,
  required bool isClosed,
}) {
  final s = (status ?? '').trim().toLowerCase();
  if (s == 'cancelled' || s == 'canceled') {
    return RegistrationClosedReason(
        l.eventCancelledTitle, l.eventCancelledMessage);
  }
  if (s == 'postponed') {
    return RegistrationClosedReason(
        l.eventPostponedTitle, l.eventPostponedMessage);
  }
  if (!isClosed) return null;
  final date = DateTime.tryParse(eventDate ?? '');
  final now = DateTime.now();
  final past = date != null &&
      date.toLocal().isBefore(DateTime(now.year, now.month, now.day));
  if (s == 'completed' || past) {
    return RegistrationClosedReason(
        l.eventCompletedTitle, l.eventCompletedMessage);
  }
  return RegistrationClosedReason(
      l.internalEventRegistrationClosed, l.registrationClosedMessage);
}
