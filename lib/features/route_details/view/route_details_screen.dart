import 'package:adcc/core/constants/api_endpoints.dart';
import 'package:adcc/core/constants/cosmatic_imgs.dart';
import 'package:adcc/core/models/lookup_model.dart';
import 'package:adcc/core/services/lookup_service.dart';
import 'package:adcc/features/route_details/view/sections/route_communities_section.dart';
import 'package:adcc/features/event_details/view/event_details_screen.dart';
import 'package:adcc/features/route_details/view/sections/route_events_section.dart';
import 'package:adcc/features/routes/Models/event_model.dart';
import 'package:adcc/features/routes/Models/track_model.dart';
import 'package:adcc/features/routes/services/tracks_services.dart';
import 'package:adcc/core/utils/share_helper.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'sections/route_header_section.dart';
import 'sections/route_title_section.dart';
import 'sections/route_description_section.dart';
import 'sections/route_details_grid_section.dart';
import 'sections/route_facilities_section.dart';
import 'sections/route_photos_section.dart';
import 'sections/route_action_buttons_section.dart';

class RouteDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> routeData;

  const RouteDetailsScreen({
    super.key,
    required this.routeData,
  });

  @override
  State<RouteDetailsScreen> createState() => _RouteDetailsScreenState();
}

class _RouteDetailsScreenState extends State<RouteDetailsScreen> {
  static const double _sectionGap = 24;

  final TracksService _tracksService = TracksService();

  TrackModel? _track;
  bool _isLoadingTrack = false;

  List<LookupModel> _trackFacilityLookups = [];

  List<EventModel> _trackEvents = [];
  bool _isLoadingEvents = false;

  @override
  void initState() {
    super.initState();
    _loadTrackDetails();
    _loadTrackEvents();
    _loadTrackFacilityLookups();
  }

  Future<void> _loadTrackDetails() async {
    final trackId = widget.routeData['id']?.toString() ??
        widget.routeData['_id']?.toString();

    if (trackId == null || trackId.isEmpty) return;

    setState(() => _isLoadingTrack = true);

    try {
      final track = await _tracksService.getTrackById(trackId);
      if (mounted) {
        setState(() {
          _track = track;
          _isLoadingTrack = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTrack = false);
      }
    }
  }

  Future<void> _loadTrackEvents() async {
    final trackId = widget.routeData['id']?.toString() ??
        widget.routeData['_id']?.toString();

    if (trackId == null || trackId.isEmpty) return;

    setState(() => _isLoadingEvents = true);

    try {
      final events = await _tracksService.getTrackRelatedEvents(trackId);

      if (mounted) {
        setState(() {
          _trackEvents = events;
          _isLoadingEvents = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingEvents = false);
      }
    }
  }

  Future<void> _loadTrackFacilityLookups() async {
    try {
      LookupService.instance.clearCache();
      final lookups = await LookupService.instance
          .getLookups(ApiEndpoints.lookupTypeTrackFacility, forceRefresh: true);
      if (!mounted) return;
      setState(() => _trackFacilityLookups = lookups);
    } catch (_) {
      if (!mounted) return;
      setState(() => _trackFacilityLookups = const []);
    }
  }

  Map<String, String> _resolveFacilityDetails(String original) {
    final raw = original.trim();
    if (raw.isEmpty) return {'label': '', 'icon': ''};

    final locale = Localizations.localeOf(context).languageCode;
    for (final lookup in _trackFacilityLookups) {
      final candidates = {
        lookup.value.trim(),
        lookup.label.trim(),
        lookup.labelAr.trim(),
      }.where((item) => item.isNotEmpty).toSet();

      if (candidates.any((item) => item.toLowerCase() == raw.toLowerCase())) {
        return {
          'label': lookup.displayFor(locale),
          'icon': (lookup.icon ?? '').trim(),
        };
      }
    }

    return {'label': raw, 'icon': ''};
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingTrack || _track == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: CachedNetworkImageProvider(TrackImgs.trackBackground),
              fit: BoxFit.cover,
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFF09902),
            ),
          ),
        ),
      );
    }

    // Only details the track actually has (no placeholders or defaults).
    final routeDetails = <String, String>{
      if (_distanceLabel() != null) 'distance': _distanceLabel()!,
      if (_elevationLabel() != null) 'elevation': _elevationLabel()!,
      if (_capitalize(_track!.type) != '—') 'type': _capitalize(_track!.type),
      if (_avgTimeLabel() != null) 'avg_time': _avgTimeLabel()!,
      if (_resolvePaceLabel() != null) 'pace': _resolvePaceLabel()!,
    };

    final facilities = _track!.facilities
        .map((facility) => _resolveFacilityDetails(facility))
        .where((facility) =>
            (facility['label'] ?? '').toString().trim().isNotEmpty)
        .toList();

    final List<String> photos = [];

    if (_track!.galleryImages.isNotEmpty) {
      photos.addAll(_track!.galleryImages);
    } else if (_track!.image.isNotEmpty) {
      photos.add(_track!.image);
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: CachedNetworkImageProvider(TrackImgs.trackBackground),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              RouteHeaderSection(
                imagePath: _track!.image,
                onBack: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              const SizedBox(height: 16),
              RouteTitleSection(
                title: _track!.title,
                status: _track!.status,
                onShare: () {
                  ShareHelper.share(
                    context,
                    ShareHelper.route(_track!.title, _track!.id,
                        AppLocalizations.of(context)!),
                    subject: AppLocalizations.of(context)!.share_route_subject,
                  );
                },
              ),
              const SizedBox(height: 9),
              RouteDescriptionSection(
                description: _track!.description,
              ),
              // Every section below sits the same distance apart (as on the
              // event page); sections with nothing to show are left out so
              // they don't leave a double gap.
              for (final section in <Widget>[
                if (routeDetails.isNotEmpty)
                  RouteDetailsGridSection(routeDetails: routeDetails),
                if (facilities.isNotEmpty)
                  RouteFacilitiesSection(facilities: facilities),
                if (photos.isNotEmpty) RoutePhotosSection(photoPaths: photos),
                if (_isLoadingEvents || _trackEvents.isNotEmpty)
                  _buildEventsSection(),
                RouteCommunitiesSection(trackId: _track!.id),
              ]) ...[
                const SizedBox(height: _sectionGap),
                section,
              ],
              const SizedBox(height: _sectionGap),
            ],
          ),
        ),
      ),
    );
  }

  /// "120" -> "120 m"; text that already has a unit is kept as is.
  String _capitalize(Object? raw) {
    final value = (raw ?? '').toString().trim();
    if (value.isEmpty) return '—';
    return value[0].toUpperCase() + value.substring(1);
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _fmtNum(num n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();

  String? _distanceLabel() {
    final d = _track!.distance;
    if (d == null || d <= 0) return null;
    return '${_fmtNum(d)} ${_isArabic ? 'كم' : 'km'}';
  }

  /// 0 is the dashboard default (not filled in), so it is not shown.
  String? _elevationLabel() {
    final raw = _track!.elevation.trim();
    if (raw.isEmpty) return null;
    final n = num.tryParse(raw);
    if (n == null) return raw;
    if (n <= 0) return null;
    return '${_fmtNum(n)} ${_isArabic ? 'م' : 'm'}';
  }

  /// The dashboard's "Estimated ride time" is free text ("2-3 hours"); older
  /// tracks have `avgtime` in minutes. A bare number gets a unit: small
  /// numbers are hours ("1"), larger ones minutes ("45").
  String? _avgTimeLabel() {
    var raw = _track!.estimatedTime.trim();
    var minutesOnly = false;
    if (raw.isEmpty) {
      raw = _track!.avgtime.trim();
      minutesOnly = true;
    }
    if (raw.isEmpty) return null;
    final n = num.tryParse(raw);
    if (n == null) return raw;
    if (n <= 0) return null;
    final hours = !minutesOnly && n < 10;
    if (_isArabic) return '${_fmtNum(n)} ${hours ? 'ساعة' : 'دقيقة'}';
    return '${_fmtNum(n)} ${hours ? (n == 1 ? 'hr' : 'hrs') : 'min'}';
  }

  /// From the track's pace, else its difficulty; nothing when neither is set.
  String? _resolvePaceLabel() {
    final l10n = AppLocalizations.of(context)!;
    final pace = _track!.pace.trim();
    if (pace.isNotEmpty) return pace;

    final difficulty = _track!.difficulty.trim().toLowerCase();
    if (difficulty.isEmpty) return null;
    if (difficulty.contains('easy') || difficulty.contains('beginner')) {
      return l10n.pace_beginner_casual;
    }
    if (difficulty.contains('medium') || difficulty.contains('intermediate')) {
      return l10n.intermediate;
    }
    if (difficulty.contains('hard') || difficulty.contains('advanced')) {
      return l10n.pace_fast_challenging;
    }
    return _capitalize(difficulty);
  }

  Widget _buildEventsSection() {
    if (_isLoadingEvents) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: CircularProgressIndicator(
            color: Color(0XFF27B96A),
          ),
        ),
      );
    }

    if (_trackEvents.isEmpty) return const SizedBox.shrink();

    return RouteEventsSection(
      events: _trackEvents,
      onShareTap: (event) {
        ShareHelper.shareEvent(
          context,
          EventShareInfo(
            id: event.id,
            title: event.title,
            date: event.eventDate.toIso8601String(),
            startTime: event.eventTime,
            imageUrl: event.mainImage.isNotEmpty ? event.mainImage : event.eventImage,
          ),
        );
      },
      onTapEvent: (event) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventDetailsScreen(eventId: event.id),
          ),
        );
      },
    );
  }
}
