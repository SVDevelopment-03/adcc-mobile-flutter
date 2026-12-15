import 'package:adcc/core/utils/distance_format.dart';
import 'package:adcc/core/utils/event_category_label.dart';
import 'package:adcc/core/utils/responsive.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:adcc/core/constants/cosmatic_imgs.dart';
import 'package:adcc/features/event_details/view/event_details_screen.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:adcc/core/widgets/whole_image.dart';
import 'package:adcc/utils/date_utils.dart';

class SpecialRideCard extends StatelessWidget {
  static const double _cardHeight = 329;

  final String imagePath;
  final String title;
  final String date;
  final String? time;
  final String? distance;
  final String? location;
  final String? venue;
  final String? riders;
  final String? eventType;
  final String? groupName;
  final String? city;
  final String? eventId;
  final VoidCallback? onShare;
  final VoidCallback? onTap;
  final VoidCallback? onOpen;
  final double width;
  final Color badgeColor;
  final Color badgeTextColor;
  final Color shareBackgroundColor;
  final Color shareIconColor;

  /// Internal events register through their own form: the card shows their
  /// tracks instead of the category badge, time, distance, city and venue.
  final bool isInternal;

  /// Track names (one line) of an internal event.
  final String? internalTracks;

  /// Admin status; Postponed / Cancelled get their own chip (as on the website).
  final String? status;

  const SpecialRideCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.date,
    this.time,
    this.distance,
    this.location,
    this.venue,
    this.riders,
    this.eventType,
    this.groupName,
    this.city,
    this.eventId,
    this.onShare,
    this.onTap,
    this.onOpen,
    this.status,
    this.width = 358,
    this.badgeColor = const Color(0xFFE7E4DB),
    this.badgeTextColor = Colors.black,
    this.shareBackgroundColor = const Color(0XFF7F318C),
    this.shareIconColor = Colors.white,
    this.isInternal = false,
    this.internalTracks,
  });

  bool get _isNetworkImage =>
      imagePath.startsWith('http://') || imagePath.startsWith('https://');

  bool get _isBase64Image => imagePath.startsWith('data:image/');

  Uint8List _base64Decode(String dataUri) {
    final base64String =
        dataUri.contains(',') ? dataUri.split(',')[1] : dataUri;
    return base64Decode(base64String);
  }

  /// Whole image, never cropped (blurred copy fills the rest of the card).
  Widget _buildImage() {
    // Pinned to the top so the info panel at the bottom doesn't cover it.
    return WholeImage.fromSource(
      imagePath,
      fallback: _imageFallback(),
      alignment: Alignment.topCenter,
      // Keep the whole image above the info panel (blur fills behind it).
      imagePadding: const EdgeInsets.only(bottom: 160),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.error_outline, size: 48, color: Colors.grey),
    );
  }

  void _openDetails(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }

    final id = eventId ?? '';
    if (id.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(eventId: id),
      ),
    );
  }

  String get _statusKey => (status ?? '').trim().toLowerCase();
  bool get _isPostponed => _statusKey == 'postponed';
  bool get _isCancelled => _statusKey == 'cancelled' || _statusKey == 'canceled';

  String _statusText(AppLocalizations l) => _isCancelled
      ? l.cancelled
      : _isPostponed
          ? l.postponed
          : l.event_status_open;

  List<Color>? get _statusColors => _isCancelled
      ? const [Color(0xFFC62828), Color(0xFFC62828)]
      : _isPostponed
          ? const [Color(0xFFE8A317), Color(0xFFE8A317)]
          : null;

  Widget _chip(String text, {double? maxWidth, List<Color>? colors}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? 150),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: colors ??
                const [
                  Color(0xFF381D8C),
                  Color(0xFF7F318C),
                ],
          ),
          borderRadius: BorderRadius.circular(4.97),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 9.94,
            fontWeight: FontWeight.w400,
            height: 1,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _metaItem({
    required Widget icon,
    required String text,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 14, height: 14, child: FittedBox(child: icon)),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.82,
                fontWeight: FontWeight.w400,
                height: 1.3,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final typeText = localizedEventCategory(context, eventType ?? l.event_badge_race);
    final cityText = (city ?? location ?? l.defaultCity).trim();
    // Null when the event has no distance, so "0 km" is never shown.
    final distanceText = distanceLabelOrNull(distance);
    final groupText = groupName?.trim();

    return GestureDetector(
      onTap: () => _openDetails(context),
      child: SizedBox(
        width: fitCardWidth(context, width),
        height: _cardHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImage(),
              if (!isInternal)
              Positioned(
                left: 15,
                top: 14,
                child: IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: fitCardWidth(context, width) - 80),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        typeText.isEmpty ? l.event_badge_race : typeText,
                        maxLines: 2,
                        softWrap: true,
                        overflow: TextOverflow.visible,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 1.05,
                          color: badgeTextColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 15,
                top: 17,
                child: InkWell(
                  onTap: onShare,
                  borderRadius: BorderRadius.circular(50),
                  child: Container(
                    height: 25,
                    width: 25,
                    decoration: BoxDecoration(
                      color: shareBackgroundColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.share,
                      size: 15,
                      color: shareIconColor,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 15,
                right: 15,
                bottom: 17,
                child: Container(
                  height: 148,
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    image: const DecorationImage(
                      image: CachedNetworkImageProvider(
                        EventsImgs.EventCardDetailBackground,
                      ),
                      fit: BoxFit.cover,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: onOpen,
                            child: _chip(_statusText(l),
                                maxWidth: 90, colors: _statusColors),
                          ),
                          if (groupText != null && groupText.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _chip(groupText, maxWidth: 180),
                          ],
                        ],
                      ),
                      const SizedBox(height: 11),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          height: 1.15,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          _metaItem(
                            // The supplied calender.svg only wraps a bitmap,
                            // so the bitmap itself is used.
                            icon: Image.asset('assets/icons/calendar_new.png'),
                            text: date,
                            flex: 5,
                          ),
                          if (!isInternal) ...[
                          const SizedBox(width: 12),
                          _metaItem(
                            icon: SvgPicture.asset('assets/icons-new/time.svg'),
                            text: formatTime12h(time ?? '5:30 AM'),
                            flex: 4,
                          ),
                          ],
                          if (!isInternal && distanceText != null) ...[
                            const SizedBox(width: 12),
                            _metaItem(
                              icon: SvgPicture.asset('assets/icons-new/km.svg'),
                              text: distanceText,
                              flex: 3,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 9),
                      if (isInternal)
                        Row(
                          children: [
                            _metaItem(
                              icon: SvgPicture.asset(
                                  'assets/icons-new/track.svg'),
                              text: (internalTracks ?? '').trim().isEmpty
                                  ? l.various_tracks
                                  : internalTracks!.trim(),
                            ),
                          ],
                        )
                      else
                      Row(
                        children: [
                          _metaItem(
                            icon: SvgPicture.asset(
                                'assets/icons-new/location.svg'),
                            text: cityText.isEmpty ? l.defaultCity : cityText,
                            flex: 5,
                          ),
                          const SizedBox(width: 12),
                          _metaItem(
                            icon: SvgPicture.asset('assets/icons-new/track.svg'),
                            text: venue ??
                                AppLocalizations.of(context)!.various_tracks,
                            flex: 8,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
