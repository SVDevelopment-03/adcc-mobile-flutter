import 'package:adcc/core/constants/api_endpoints.dart';
import 'package:adcc/core/services/lookup_service.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Event categories arrive as English backing values ("Community Ride").
/// Returns the dashboard's localized label when the lookup list is cached,
/// otherwise the app's own translation, otherwise the text unchanged.
String localizedEventCategory(BuildContext context, String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return text;
  final locale = Localizations.localeOf(context).languageCode;
  final fromLookup = LookupService.instance.cachedDisplayFor(
      ApiEndpoints.lookupTypeEventCategory, text, locale);
  if (fromLookup != null && fromLookup.isNotEmpty) return fromLookup;
  final l = AppLocalizations.of(context);
  if (l == null) return text;
  return switch (text.toLowerCase()) {
    'race' || 'races' || 'racing' => l.event_badge_race,
    'community ride' || 'community rides' => l.event_badge_community_ride,
    'training & clinics' || 'training' => l.event_badge_training,
    'awareness rides' || 'awareness ride' => l.event_badge_awareness,
    'corporate events' || 'corporate' => l.event_badge_corporate,
    'national events' || 'national' => l.event_badge_national,
    _ => text,
  };
}
