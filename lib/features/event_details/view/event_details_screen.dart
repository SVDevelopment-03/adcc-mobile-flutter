import 'package:adcc/core/utils/event_category_label.dart';
import 'package:adcc/core/utils/registration_closed_reason.dart';
import 'package:adcc/core/constants/api_endpoints.dart';
import 'package:adcc/core/constants/cosmatic_imgs.dart';
import 'package:adcc/core/models/lookup_model.dart';
import 'package:adcc/core/services/lookup_service.dart';
import 'package:adcc/core/theme/app_colors.dart';
import 'package:adcc/features/auth/view/registrationScreen/create_account.dart';
import 'package:adcc/features/communities/view/community_type_details.dart';
import 'package:adcc/features/communities/services/communities_service.dart';
import 'package:adcc/features/event_details/view/sections/event_facilities_section.dart';
import 'package:adcc/features/event_details/view/sections/event_image_banner.dart';
import 'package:adcc/features/event_details/view/sections/event_info.dart';
import 'package:adcc/features/event_details/view/sections/event_quick_info.dart';
import 'package:adcc/features/event_details/view/sections/event_rewards_section.dart';
import 'package:adcc/features/event_details/view/sections/required_gear_section.dart';
import 'package:adcc/features/events/Model/model_events.dart';
import 'package:adcc/features/events/services/events_service.dart';
import 'package:adcc/features/profile/models/profile_history_models.dart';
import 'package:adcc/features/profile/repositories/profile_repository.dart';
import 'package:adcc/features/events/view/complete_event_result.dart';
import 'package:adcc/features/events/view/cancel_registration.dart';
import 'package:adcc/features/events/view/internal_event_registration_screen.dart';
import 'package:adcc/core/utils/share_helper.dart';
import 'package:adcc/features/events/view/join_event.dart';
import 'package:adcc/core/services/token_storage_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;

  const EventDetailsScreen({
    super.key,
    required this.eventId,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  /// The same gap between every section of the page.
  static const double _sectionGap = 24;

  bool isRegistered = false;
  bool isStatusLoading = true;
  bool isLoading = false;
  bool _isGuest = false;
  Event? _event;
  final EventsService _eventsService = EventsService();
  final CommunitiesService _communitiesService = CommunitiesService();
  final ProfileRepository _profileRepository = ProfileRepository();
  List<LookupModel> _eventAmenityLookups = [];
  List<ProfileBadgeItem> _badgeCatalog = [];
  String? _selectedBadgeImageOrEmoji;
  static const Color _primaryBlue = Color(0XFF1B1A6E);
  static const Color _softBlue = Color(0XFF1B1A6E);

  String get _title =>
      _event?.title.trim().isNotEmpty == true ? _event!.title : '';

  String get _description => _event?.description?.trim().isNotEmpty == true
      ? _event!.description!
      : '';

  String get _category =>
      _event?.category?.trim().isNotEmpty == true ? _event!.category! : '';

  String get _city => _event?.city?.trim().isNotEmpty == true
      ? _event!.city!
      : (_event?.additionalData?['trackId'] is Map
          ? (_event!.additionalData!['trackId']['city']?.toString() ?? '')
          : '');

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  /// Title of the community linked to the event (the backend populates
  /// `communityId` as `{_id, title, titleAr}`). Empty when the event has no
  /// community — never the creating admin's name.
  String get _communityName {
    final community = _event?.additionalData?['communityId'];
    if (community is! Map) return '';

    final english =
        (community['title'] ?? community['name'])?.toString().trim() ?? '';
    final arabic =
        (community['titleAr'] ?? community['nameAr'])?.toString().trim() ?? '';
    if (_isArabic && arabic.isNotEmpty) return arabic;
    return english.isNotEmpty ? english : arabic;
  }

  /// Organiser chosen in the dashboard. The backend sends the raw lookup value
  /// as `organizedBy` and its localized label as `organizedByName`. Empty when
  /// no organiser was set.
  String get _organizerName {
    final data = _event?.additionalData;
    final name =
        (data?['organizedByName'] ?? data?['organizedBy'])?.toString().trim();
    return (name == null || name.toLowerCase() == 'null') ? '' : name;
  }

  /// Schedule entries added in the dashboard, in their configured order.
  /// Empty when none were added, so the section is hidden.
  List<Map<String, dynamic>> get _scheduleItems {
    final items = (_event?.schedule ?? const <Map<String, dynamic>>[])
        .where((item) =>
            (item['title']?.toString().trim().isNotEmpty ?? false) ||
            (item['time']?.toString().trim().isNotEmpty ?? false))
        .toList();
    items.sort((a, b) {
      final orderA = a['order'] is num ? (a['order'] as num) : 0;
      final orderB = b['order'] is num ? (b['order'] as num) : 0;
      return orderA.compareTo(orderB);
    });
    return items;
  }

  String _scheduleTitle(Map<String, dynamic> item) {
    final english = item['title']?.toString().trim() ?? '';
    final arabic = item['titleAr']?.toString().trim() ?? '';
    if (_isArabic && arabic.isNotEmpty) return arabic;
    return english.isNotEmpty ? english : arabic;
  }

  String get _trackName {
    final additionalTrack = _event?.additionalData?['trackName']?.toString();
    if (additionalTrack != null && additionalTrack.trim().isNotEmpty) {
      return additionalTrack.trim();
    }

    final trackPayload =
        _event?.additionalData?['trackId'] ?? _event?.additionalData?['track'];

    if (trackPayload is Map) {
      final title =
          trackPayload['title']?.toString() ?? trackPayload['name']?.toString();
      if (title != null && title.trim().isNotEmpty) {
        return title.trim();
      }
    }

    if (trackPayload is String && trackPayload.trim().isNotEmpty) {
      return trackPayload.trim();
    }

    final address = _event?.address?.trim();
    if (address != null && address.isNotEmpty) return address;

    return '';
  }

  @override
  void initState() {
    super.initState();
    _initializeGuestState();
    _checkMemberStatus();
    _fetchEventDetails();
    _loadBadgeCatalog();
    _loadEventAmenityLookups();
  }

  Future<void> _initializeGuestState() async {
    final isGuest = await TokenStorageService.isGuestUser();
    if (!mounted) return;
    setState(() => _isGuest = isGuest);
  }

  /// Sponsor/third-party registration page set on the event in the dashboard,
  /// or null when the event is registered in-app.
  Uri? get _externalRegistrationUri {
    final link = (_event?.registrationLink ?? '').trim();
    if (link.isEmpty) return null;
    final uri = Uri.tryParse(link);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return null;
    }
    return uri;
  }

  /// Same as the website: an event with a third-party link registers there,
  /// not through the in-app form.
  Future<void> _openExternalRegistration(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (opened || !mounted) return;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isArabic
            ? 'تعذّر فتح صفحة التسجيل. يرجى المحاولة مرة أخرى.'
            : 'Could not open the registration page. Please try again.'),
      ),
    );
  }

  Future<void> _refreshEventState() async {
    await Future.wait([
      _checkMemberStatus(),
      _fetchEventDetails(),
      _loadBadgeCatalog(),
    ]);
  }

  Future<void> _checkMemberStatus() async {
    setState(() => isStatusLoading = true);

    final result = await _eventsService.getMemberStatus(
      eventId: widget.eventId,
    );

    if (!mounted) return;

    if (result.success) {
      setState(() {
        isRegistered = result.data ?? false;
        isStatusLoading = false;
      });
    } else {
      setState(() {
        isRegistered = false;
        isStatusLoading = false;
      });
    }
  }

  Future<void> _fetchEventDetails() async {
    final eventId = widget.eventId.trim();
    if (eventId.isEmpty) {
      debugPrint('EventDetailsScreen: empty eventId; skipping API request.');
      return;
    }

    final result = await _eventsService.getEventById(eventId);

    if (!mounted) return;

    if (result.success && result.data != null) {
      setState(() {
        _event = result.data;
      });
      _updateSelectedBadgeImage();
    }
  }

  Future<void> _loadBadgeCatalog() async {
    try {
      final badges = await _profileRepository.fetchUserBadges();
      if (!mounted) return;
      setState(() {
        _badgeCatalog = badges;
      });
      _updateSelectedBadgeImage();
    } catch (_) {
      // ignore errors silently for reward icons
    }
  }

  Future<void> _loadEventAmenityLookups() async {
    try {
      LookupService.instance.clearCache();
      final lookups = await LookupService.instance.getLookups(
        ApiEndpoints.lookupTypeEventAmenity,
        forceRefresh: true,
      );
      if (!mounted) return;
      setState(() => _eventAmenityLookups = lookups);
    } catch (_) {
      if (!mounted) return;
      setState(() => _eventAmenityLookups = const []);
    }
  }

  Map<String, String> _resolveAmenityDetails(String original) {
    final raw = original.trim();
    if (raw.isEmpty) return {'label': '', 'icon': ''};

    final locale = Localizations.localeOf(context).languageCode;
    for (final lookup in _eventAmenityLookups) {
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

  void _updateSelectedBadgeImage() {
    if (_event == null || _badgeCatalog.isEmpty) return;

    final rewardBadgeName = _event!.rewardBadgeName;
    if (rewardBadgeName.isEmpty) return;

    final normalizedRewardBadge = _normalizeBadgeKey(rewardBadgeName);
    final match = _badgeCatalog.firstWhere(
      (badge) => _normalizeBadgeKey(badge.name) == normalizedRewardBadge,
      orElse: () => const ProfileBadgeItem(
        id: '',
        name: '',
        imageUrl: '',
        iconKey: '',
        iconEmoji: '',
        earned: false,
        earnedAt: null,
      ),
    );

    if (match.imageUrl.isNotEmpty) {
      setState(() {
        _selectedBadgeImageOrEmoji = match.imageUrl;
      });
      return;
    }

    if (match.iconEmoji.isNotEmpty) {
      setState(() {
        _selectedBadgeImageOrEmoji = match.iconEmoji;
      });
    }
  }

  String _normalizeBadgeKey(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<void> _navigateToCommunity() async {
    final l = AppLocalizations.of(context)!;
    if (_event?.additionalData?['communityId'] == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.communityInfoNotAvailable)),
      );
      return;
    }

    final communityPayload = _event!.additionalData!['communityId'];
    final communityId = communityPayload is Map
        ? (communityPayload['_id']?.toString() ??
            communityPayload['id']?.toString() ??
            '')
        : communityPayload?.toString();

    if (communityId == null || communityId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.invalidCommunityId)),
      );
      return;
    }

    final result = await _communitiesService.getCommunityById(
      communityId: communityId,
    );

    if (!mounted) return;

    if (result.success && result.data != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CommunityCityDetails(community: result.data!),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? l.failedToLoadCommunity)),
      );
    }
  }

  List<Map<String, dynamic>> _buildFacilities(BuildContext context) {
    final amenities = _event?.amenities;
    if (amenities == null || amenities.isEmpty) {
      return const [];
    }

    return amenities
        .where((amenity) => amenity.trim().isNotEmpty)
        .map((amenity) => _resolveAmenityDetails(amenity))
        .where(
            (amenity) => (amenity['label'] ?? '').toString().trim().isNotEmpty)
        .toList();
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  List<EventRewardItem> _buildRewardItems(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final rewardItems = <EventRewardItem>[];

    if (_event != null) {
      if (_event!.rewardPoints > 0) {
        rewardItems.add(EventRewardItem(
          iconPath: "assets/icons/award1.png",
          label: "${_event!.rewardPoints} ${l.points}",
        ));
      }

      final badgeName = _event!.rewardBadgeName;
      if (badgeName.isNotEmpty) {
        rewardItems.add(EventRewardItem(
          iconPath: _selectedBadgeImageOrEmoji?.isNotEmpty == true
              ? _selectedBadgeImageOrEmoji!
              : "assets/icons/award1.png",
          label: badgeName,
        ));
      }
    }

    // Empty when the dashboard has no points or badge for this event; the
    // Rewards & Badges section is hidden in that case.
    return rewardItems;
  }

  Future<void> _openInternalRegistration() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InternalEventRegistrationScreen(
          event: _event!,
          isGuest: _isGuest,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) await _refreshEventState();
  }

  /// Why this event can't be joined, or null when Join should show.
  /// Postponed / Cancelled always block. Completed / closed / past events block
  /// unless the rider is registered (they keep "View past result" / "Registered").
  RegistrationClosedReason? _registrationClosedReason(AppLocalizations l) {
    final event = _event;
    if (event == null) return null;
    final s = (event.status ?? '').trim().toLowerCase();
    final cancelledOrPostponed =
        s == 'postponed' || s == 'cancelled' || s == 'canceled';
    if (!cancelledOrPostponed && (isStatusLoading || isRegistered)) return null;
    return registrationClosedReason(
      l,
      status: event.status,
      eventDate: event.eventDate,
      isClosed: event.isRegistrationClosed,
    );
  }

  Widget _buildBlockedStatusAction(
      BuildContext context, RegistrationClosedReason reason) {
    final l = AppLocalizations.of(context)!;
    final s = (_event?.status ?? '').trim().toLowerCase();
    final color = s == 'cancelled' || s == 'canceled'
        ? const Color(0xFFC62828)
        : s == 'postponed'
            ? const Color(0xFFE8A317)
            : Colors.grey;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: color,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              reason.title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          reason.message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF6A7282),
            height: 1.4,
          ),
        ),
        if (isRegistered) ...[
          const SizedBox(height: 12),
          Text(
            l.you_already_registered_for_event,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  /// Join / Registered button of an internal event. As on the website, guests
  /// can register too. A registration can't be withdrawn here: the submitted
  /// form stays with the organiser.
  Widget _buildInternalEventAction(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (isStatusLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final closed = !isRegistered && _event?.isRegistrationClosed == true;
    final label = isRegistered
        ? l.registeredLabel
        : closed
            ? l.internalEventRegistrationClosed
            : l.joinEvent;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed:
                (isRegistered || closed) ? null : _openInternalRegistration,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              disabledBackgroundColor:
                  isRegistered ? const Color(0xFF019839) : Colors.grey,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isRegistered) ...[
                  const Icon(Icons.check_circle, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isRegistered) ...[
          const SizedBox(height: 12),
          Text(
            l.you_already_registered_for_event,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6A7282),
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: CachedNetworkImageProvider(EventsImgs.eventBackground),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 22),
            children: [
              EventImageBanner(
                base64Image: _event?.mainImage,
                onBackTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  _title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // No "Description" heading: the text follows the title.
                    SizedBox(
                      width: 337,
                      child: Text(
                        _description,
                        // overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.35,
                          letterSpacing: 0,
                          color: Color(0XFF1A1C20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _sectionGap),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: _SmallInfoCard(
                        imagePath: "assets/icons/type.png",
                        title: AppLocalizations.of(context)!.typeLabel,
                        value: localizedEventCategory(context, _category),
                      ),
                    ),
                    if (_communityName.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: _navigateToCommunity,
                          child: _SmallInfoCard(
                            imagePath: "assets/icons/member-indicator.png",
                            title: AppLocalizations.of(context)!.communityLabel,
                            value: _communityName,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: _SmallInfoCard(
                        imagePath: "assets/icons/city-indicator.png",
                        title: AppLocalizations.of(context)!.cityLabel,
                        value: _city,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SmallInfoCard(
                        imagePath: "assets/icons/track-indicator.png",
                        title: AppLocalizations.of(context)!.trackLabel,
                        value: _trackName,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _sectionGap),
              EventQuickInfoSection(event: _event),
              // Organised-by: only when an organiser was set in the dashboard.
              if (_organizerName.isNotEmpty) ...[
                const SizedBox(height: _sectionGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    AppLocalizations.of(context)!.organizedBy,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: AppColors.lightBeige, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        /// Icon
                        Container(
                          height: 44,
                          width: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8DEF9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.directions_bike,
                            color: AppColors.charcoal,
                            size: 20,
                          ),
                        ),

                        const SizedBox(width: 12),

                        /// Organiser name
                        Expanded(
                          child: Text(
                            _organizerName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.charcoal,
                            ),
                          ),
                        ),

                        // The button opens the event's community, so it only
                        // shows when the event is linked to one.
                        if (_communityName.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          SizedBox(
                            height: 34,
                            child: ElevatedButton(
                              onPressed: _navigateToCommunity,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryBlue,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                AppLocalizations.of(context)!.viewCommunity,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFFEFD7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              // Schedule: only when entries were added in the dashboard.
              if (_scheduleItems.isNotEmpty) ...[
                const SizedBox(height: _sectionGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    AppLocalizations.of(context)!.eventSchedule,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 74,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    itemCount: _scheduleItems.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (context, index) {
                      final item = _scheduleItems[index];
                      return _ScheduleCard(
                        time: item['time']?.toString().trim() ?? '',
                        label: _scheduleTitle(item),
                      );
                    },
                  ),
                ),
              ],
              // Facilities: only when the event has some (no empty double gap).
              if (_buildFacilities(context).isNotEmpty) ...[
                const SizedBox(height: _sectionGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: EventFacilitiesSection(
                    facilities: _buildFacilities(context),
                  ),
                ),
              ],
              const SizedBox(height: _sectionGap),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: EventInfo(event: _event),
              ),
              const SizedBox(height: _sectionGap),
              // Carries its own bottom spacing; renders nothing when empty.
              RequiredGearSection(event: _event),
              if (_buildRewardItems(context).isNotEmpty) ...[
                EventRewardSection(
                  rewards: _buildRewardItems(context),
                ),
                const SizedBox(height: _sectionGap),
              ],
              // External events register on another site, so there is no
              // in-app participant list to preview.
              if (_externalRegistrationUri == null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCECBED),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.lightBeige,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      /// Left icon box
                      Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8DEF9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.groups_rounded,
                            size: 26,
                            color: AppColors.deepRed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      /// Title + subtitle
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.participantsPreview,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _event == null
                                ? AppLocalizations.of(context)!.loading
                                : AppLocalizations.of(context)!
                                    .ridersRegistered(
                                        _event!.registeredCount
                                            .toString()),
                            style: TextStyle(
                              fontSize: 11.2,
                              fontWeight: FontWeight.w700,
                              color: AppColors.charcoal.withValues(alpha: 0.60),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: _sectionGap),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                // Internal events: Join opens the website registration form
                child: _registrationClosedReason(
                            AppLocalizations.of(context)!) !=
                        null
                    ? _buildBlockedStatusAction(
                        context,
                        _registrationClosedReason(
                            AppLocalizations.of(context)!)!)
                    : _event?.isInternal == true
                    ? _buildInternalEventAction(context)
                    : isStatusLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                // Guests need an account only for in-app
                                // registration; an external link opens for anyone.
                                child: _isGuest &&
                                        _externalRegistrationUri == null
                                    ? ElevatedButton(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const CreateAccountScreen(),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _primaryBlue,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: Text(
                                          AppLocalizations.of(context)!
                                              .loginToRegister,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : ElevatedButton(
                                        onPressed: () async {
                                          if (isRegistered) {
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    CompleteEvenetResult(
                                                  eventId: widget.eventId,
                                                ),
                                              ),
                                            );
                                            return;
                                          }

                                          final externalUri =
                                              _externalRegistrationUri;
                                          if (externalUri != null) {
                                            await _openExternalRegistration(
                                                externalUri);
                                            return;
                                          }

                                          debugPrint(
                                              'Navigating to JoinEvent with eventId: ${widget.eventId}');
                                          final result = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => JoinEvent(
                                                eventId: widget.eventId,
                                              ),
                                            ),
                                          );

                                          if (!mounted) return;

                                          if (result == true) {
                                            await _refreshEventState();
                                          }
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _primaryBlue,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              isRegistered
                                                  ? AppLocalizations.of(
                                                          context)!
                                                      .viewPastResult
                                                  : AppLocalizations.of(
                                                          context)!
                                                      .joinEvent,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                            if (isRegistered) ...[
                                              const SizedBox(width: 8),
                                              Image.asset(
                                                "assets/icons/arrow_right.png",
                                                width: 18,
                                                height: 18,
                                                fit: BoxFit.contain,
                                                color: Colors.white,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                              ),
                              if (_isGuest &&
                                  _externalRegistrationUri == null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  AppLocalizations.of(context)!
                                      .guestCannotRegister,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6A7282),
                                    height: 1.4,
                                  ),
                                ),
                              ] else if (!_isGuest && isRegistered) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              CancelRegistrationScreen(
                                            eventId: widget.eventId,
                                          ),
                                        ),
                                      );

                                      if (!mounted) return;

                                      if (result == true) {
                                        await _refreshEventState();

                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                AppLocalizations.of(context)!
                                                    .cancelledSuccessfully),
                                          ),
                                        );
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: _primaryBlue,
                                        width: 1.4,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: Text(
                                      AppLocalizations.of(context)!
                                          .cancelRegistration,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _primaryBlue,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
              ),
              if (_event != null) ...[
                const SizedBox(height: 12),
                // Share next to Join, like the website: image + title, date, time, link.
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => ShareHelper.shareEvent(
                      context,
                      EventShareInfo(
                        id: _event!.id,
                        slug: _event!.slug,
                        title: _event!.title,
                        date: _event!.eventDate,
                        startTime: _event!.eventTime,
                        endTime: _event!.endTime,
                        imageUrl: _event!.mainImage ??
                            ((_event!.galleryImages?.isNotEmpty ?? false)
                                ? _event!.galleryImages!.first
                                : null),
                      ),
                    ),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: Text(
                      AppLocalizations.of(context)!.share_event_button,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryBlue,
                      side: const BorderSide(color: _primaryBlue, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallInfoCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String value;

  const _SmallInfoCard({
    required this.imagePath,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 98,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.lightBeige,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Image.asset(
                imagePath,
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            // overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.7,
              // height: 1.15,
              fontWeight: FontWeight.bold,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final String time;
  final String label;

  const _ScheduleCard({required this.time, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: label.length > 12 ? 132 : 114,
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _EventDetailsScreenState._softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            // overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
