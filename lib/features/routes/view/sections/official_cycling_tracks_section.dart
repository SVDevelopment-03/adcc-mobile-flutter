import 'package:adcc/core/utils/app_units.dart';
import 'package:adcc/features/route_details/view/route_details_screen.dart';
import 'package:adcc/features/routes/view/official_cycling_track_page.dart';
import 'package:adcc/features/routes/Models/track_model.dart';
import 'package:adcc/features/routes/services/tracks_services.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/section_header.dart';
import 'dart:ui';
import 'package:adcc/core/widgets/whole_image.dart';

class OfficialCyclingTracksSection extends StatefulWidget {
  const OfficialCyclingTracksSection({super.key});

  @override
  State<OfficialCyclingTracksSection> createState() =>
      _OfficialCyclingTracksSectionState();
}

class _OfficialCyclingTracksSectionState
    extends State<OfficialCyclingTracksSection> {
  final ScrollController _scrollController = ScrollController();
  final TracksService _tracksService = TracksService();
  late Future<List<TrackModel>> _futureTracks;

  @override
  void initState() {
    super.initState();
    _futureTracks = _tracksService.getAllTracks();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  static const double _cardWidth = 240;
  static const double _cardPad = 8;
  static const double _imageHeight = (_cardWidth - 2 * _cardPad) / 1.54;
  static const double _cardHeight = _imageHeight + 2 * _cardPad + 52;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3BCC7E), Colors.white],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.zero,
            child: SectionHeader(
              titleFontSize: 16, // same as event page headings
              title: AppLocalizations.of(context)!.officialCyclingTracks,
              showViewAll: true,
              onViewAll: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OfficialCyclingTracksPage(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _cardHeight,
            child: FutureBuilder<List<TrackModel>>(
              future: _futureTracks,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text(AppLocalizations.of(context)!.failedToLoadTracks));
                }

                final tracks = snapshot.data ?? [];

                if (tracks.isEmpty) {
                  return Center(child: Text(AppLocalizations.of(context)!.noTracksFound));
                }

                return ListView.separated(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: tracks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    return _buildTrackCard(
                      context: context,
                      track: tracks[index],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackCard({
    required BuildContext context,
    required TrackModel track,
  }) {
    final imagePath =
        track.image.isNotEmpty ? track.image : 'assets/images/no-img.jpg';
    final tag = track.trackType.isNotEmpty ? track.trackType : AppLocalizations.of(context)!.track;
    final title = track.title;
    final date = track.city;
    final time = AppUnits.withKm(track.distance ?? 0);
    final riders = track.status;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RouteDetailsScreen(
              routeData: {
                'id': track.id,
                'title': track.title,
                'description': track.description,
                'image': track.image,
                'city': track.city,
                'address': track.address,
                'zipcode': track.zipcode,
                'distance': track.distance,
                'elevation': track.elevation,
                'type': track.type,
                'avgtime': track.avgtime,
                'pace': track.pace,
                'facilities': track.facilities,
                'status': track.status,
                'difficulty': track.difficulty,
                'country': track.country,
                'helmetRequired': track.helmetRequired,
                'nightRidingAllowed': track.nightRidingAllowed,
                'slug': track.slug,
                'trackType': track.trackType,
                'visibility': track.visibility,
                'surfaceType': track.surfaceType,
              },
            ),
          ),
        );
      },
      child: Container(
        width: _cardWidth,
        padding: const EdgeInsets.all(_cardPad),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFFF2FFF8),
          border: Border.all(color: const Color(0xFFBDEFD3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Whole image, no blur, same box on every card.
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: double.infinity,
                height: _imageHeight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        color: const Color(0xFF34473A),
                        child: _trackImage(imagePath),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _chip(tag),
                    ),
                    if (riders.trim().isNotEmpty)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _chip(
                            riders[0].toUpperCase() + riders.substring(1)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: "Outfit",
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SvgPicture.asset("assets/icons-new/location.svg",
                          width: 13, height: 13),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _metaStyle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SvgPicture.asset("assets/icons-new/km.svg",
                          width: 13, height: 13),
                      const SizedBox(width: 4),
                      Text(time, style: _metaStyle),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const TextStyle _metaStyle = TextStyle(
    fontFamily: "Outfit",
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.charcoal,
  );

  Widget _trackImage(String imagePath) {
    final provider = imagePath.startsWith('assets/')
        ? AssetImage(imagePath) as ImageProvider
        : WholeImage.providerFor(imagePath);
    final fallback = Image.asset('assets/images/no-img.jpg', fit: BoxFit.cover);
    if (provider == null) return fallback;
    return Image(
      image: provider,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  Widget _chip(String text) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
          color: const Color(0x54000000),
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: "Outfit",
              fontSize: 11,
              fontWeight: FontWeight.w400,
              height: 1.3,
              color: Color(0xFFFFF4E3),
            ),
          ),
        ),
      ),
    );
  }
}
