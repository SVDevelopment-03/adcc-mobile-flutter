import 'package:adcc/core/theme/app_colors.dart';
import 'package:adcc/features/home/models/home_models.dart';
import 'package:adcc/features/route_details/view/route_details_screen.dart';
import 'package:adcc/shared/widgets/adaptive_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../shared/widgets/section_header.dart';
import '../../routes/view/track_near_you_all.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'dart:ui';

class NearbyTracksSection extends StatelessWidget {
  final List<HomeTrackModel> tracks;
  final bool showFallback;

  const NearbyTracksSection({
    super.key,
    this.tracks = const [],
    this.showFallback = false,
  });

  @override
  Widget build(BuildContext context) {
    final data = tracks;
    if (data.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        /// HEADER
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SectionHeader(
            title: AppLocalizations.of(context)!.nearbyTracks,
            onViewAll: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TrackNearAllPage()),
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        /// TRACK LIST
        SizedBox(
          height: NearbyTrackCard.cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: data.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return NearbyTrackCard(track: data[index]);
            },
          ),
        ),
      ],
    );
  }
}

class NearbyTrackCard extends StatelessWidget {
  final HomeTrackModel track;

  const NearbyTrackCard({super.key, required this.track});

  static const double cardWidth = 286;

  /// Same shape as the track maps (2180x1416), so the whole map shows.
  static const double imageHeight = cardWidth / 1.54;
  static const double cardHeight = imageHeight + 78;

  static String _cap(String s) {
    final t = s.trim();
    return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (track.id.isNotEmpty) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RouteDetailsScreen(
                  routeData: {'id': track.id},
                ),
              ),
            );
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: cardWidth,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// IMAGE: whole track map, no crop, no blur.
              SizedBox(
                width: cardWidth,
                height: imageHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        color: const Color(0xFF34473A),
                        child: AdaptiveImage(
                          imagePath: track.image,
                          width: cardWidth,
                          height: imageHeight,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    if (track.level.trim().isNotEmpty)
                      Positioned.directional(
                        textDirection: Directionality.of(context),
                        start: 10,
                        top: 10,
                        child: _Badge(text: _cap(track.level)),
                      ),
                    if (track.status.trim().isNotEmpty)
                      Positioned.directional(
                        textDirection: Directionality.of(context),
                        end: 10,
                        top: 10,
                        child: _Badge(text: _cap(track.status)),
                      ),
                  ],
                ),
              ),

              /// INFO
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SvgPicture.asset("assets/icons-new/location.svg",
                            width: 14, height: 14),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            track.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13,
                              height: 1.2,
                              color: AppColors.textDark.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        SvgPicture.asset("assets/icons-new/km.svg",
                            width: 14, height: 14),
                        const SizedBox(width: 5),
                        Text(
                          track.distance,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            height: 1.2,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          color: const Color(0x59000000),
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              height: 1.2,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
