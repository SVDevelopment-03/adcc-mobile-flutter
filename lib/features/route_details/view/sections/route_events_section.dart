import 'package:adcc/core/utils/app_units.dart';
import 'package:adcc/core/utils/responsive.dart';
import 'package:adcc/core/theme/app_colors.dart';
import 'package:adcc/features/routes/Models/event_model.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:adcc/core/widgets/whole_image.dart';

class RouteEventsSection extends StatelessWidget {
  final List<EventModel> events;
  final void Function(EventModel event) onShareTap;
  final void Function(EventModel event)? onTapEvent;

  const RouteEventsSection({
    super.key,
    required this.events,
    required this.onShareTap,
    this.onTapEvent,
  });

  String _formatEventDate(DateTime date, BuildContext context) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final eventDate = DateTime(date.year, date.month, date.day);

    if (eventDate == DateTime(now.year, now.month, now.day)) {
      return AppLocalizations.of(context)!.today;
    }
    if (eventDate == tomorrow) return AppLocalizations.of(context)!.tomorrow;
    return DateFormat('EEE, MMM d').format(date);
  }

  String _getStatusText(String status, BuildContext context) {
    switch (status.toLowerCase()) {
      case 'upcoming':
      case 'open':
        return AppLocalizations.of(context)!.event_status_open;
      case 'full':
        return AppLocalizations.of(context)!.event_status_full;
      case 'closed':
        return AppLocalizations.of(context)!.event_status_closed;
      case 'ongoing':
        return AppLocalizations.of(context)!.live;
      case 'completed':
        return AppLocalizations.of(context)!.completed;
      case 'cancelled':
        return AppLocalizations.of(context)!.cancelled;
      case 'postponed':
        return AppLocalizations.of(context)!.postponed;
      default:
        // Anything else (e.g. Draft) is never shown to riders
        return '';
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
      case 'open':
        return const Color(0xFF328700);
      case 'full':
        return const Color(0xFFE8A317);
      case 'closed':
        return Colors.grey;
      case 'ongoing':
        return AppColors.deepRed;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      case 'postponed':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF328700);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.upcoming_events_on_track,
            style: const TextStyle(
              // Same as the event page section headings.
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 275,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final event = events[index];
                final isFeatured =
                    event.category.toLowerCase().contains('featured') ||
                        event.rank <= 3;
                final localeCode = Localizations.localeOf(context).languageCode;

                return _EventCard(
                  imageUrl: event.mainImage.isNotEmpty
                      ? event.mainImage
                      : event.eventImage,
                  title: event.displayTitle(localeCode),
                  status: _getStatusText(event.status, context),
                  statusColor: _getStatusColor(event.status),
                  frequency: _formatEventDate(event.eventDate, context),
                  location: event.displayAddress(
                      Localizations.localeOf(context).languageCode),
                  distance: AppUnits.withKm(event.distance),
                  featured: isFeatured,
                  onShareTap: () {
                    onShareTap(event);
                  },
                  onTap: () {
                    if (onTapEvent != null) {
                      onTapEvent!(event);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String status;
  final Color statusColor;
  final String frequency;
  final String location;
  final String distance;
  final bool featured;
  final VoidCallback onTap;
  final VoidCallback onShareTap;

  const _EventCard({
    required this.imageUrl,
    required this.title,
    required this.status,
    required this.statusColor,
    required this.frequency,
    required this.location,
    required this.distance,
    required this.featured,
    required this.onTap,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fitCardWidth(context, 358),
      height: 275,
      child: Material(
        // color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Positioned.fill(child: _buildImage()),
                Positioned.fill(
                    child:
                        Container(color: Colors.black.withValues(alpha: 0.12))),
                if (status.isNotEmpty)
                  Positioned(
                      top: 12,
                      left: 12,
                      child: _MiniChip(
                          text: status,
                          statusColor: statusColor,
                          // The compact chip is for Open (label is localized)
                          isRegistered: status ==
                              AppLocalizations.of(context)!.event_status_open)),
                Positioned(
                  top: 12,
                  right: 12,
                  // Same green share button as the track title.
                  child: Material(
                    color: const Color(0xFFE9FFF3),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onShareTap,
                      child: SizedBox(
                        width: 35,
                        height: 35,
                        child: Center(
                          child: Image.asset(
                            "assets/icons/share_2.png",
                            width: 18,
                            height: 18,
                            fit: BoxFit.contain,
                            color: const Color(0xFF27B96A),
                            errorBuilder: (_, __, ___) => const Icon(
                                Icons.share,
                                color: Color(0xFF27B96A),
                                size: 18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 233, 246, 255),
                      // image: DecorationImage(
                      //   image: CachedNetworkImageProvider(
                      //       TrackImgs.trackCardBackground),
                      //   fit: BoxFit.cover,
                      // ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (featured)
                          _MiniChip(
                              text: AppLocalizations.of(context)!.featured,
                              isFeatured: true),
                        if (featured) const SizedBox(height: 8),
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark)),
                        const SizedBox(height: 8),
                        const SizedBox.shrink(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetaItem(String iconPath, String text) {
    return Expanded(
      child: Row(
        children: [
          Image.asset(iconPath,
              width: 14,
              height: 14,
              errorBuilder: (_, __, ___) =>
                  const SizedBox(width: 14, height: 14)),
          const SizedBox(width: 6),
          Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary))),
        ],
      ),
    );
  }

  /// Whole image, never cropped (blurred copy fills the rest).
  Widget _buildImage() {
    return WholeImage.fromSource(imageUrl, fallback: _buildPlaceholder());
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.softCream,
      child:
          const Center(child: Icon(Icons.event, size: 40, color: Colors.grey)),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String text;
  final Color? statusColor;
  final bool isRegistered;
  final bool isFeatured;

  const _MiniChip(
      {required this.text,
      this.statusColor,
      this.isRegistered = false,
      this.isFeatured = false});

  @override
  Widget build(BuildContext context) {
    final Color bg = isFeatured
        ? const Color(0xFF267D4E)
        : isRegistered
            ? const Color(0xFF3EE606).withValues(alpha: 0.33)
            : (statusColor?.withValues(alpha: 0.33) ??
                const Color(0xFF328700).withValues(alpha: 0.33));

    return Container(
      height: isRegistered ? 20 : 24,
      width: isRegistered ? 74 : 74,
      padding:
          EdgeInsets.fromLTRB(9, isRegistered ? 3 : 5, 9, isRegistered ? 4 : 5),
      decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(isRegistered ? 4.969 : 7.52)),
      child: Center(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: isRegistered ? 9.983 : 11,
              fontWeight: FontWeight.w600,
              height: 1,
              color: Colors.white.withValues(alpha: isRegistered ? 0.9 : 1)),
        ),
      ),
    );
  }
}
