import 'dart:convert';
import 'package:adcc/core/constants/cosmatic_imgs.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/theme/app_colors.dart';
import 'dart:ui';
import 'package:adcc/core/widgets/whole_image.dart';

class TrackCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String city;
  final String distance;
  final String subtitle;
  final String difficulty;
  final String status;

  final VoidCallback? onTap;

  // sizing
  final double width;
  final double height;
  final bool routeMapStyle;

  const TrackCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.city,
    required this.distance,
    required this.subtitle,
    required this.difficulty,
    required this.status,
    this.onTap,
    this.width = double.infinity,
    this.height = 281,
    this.routeMapStyle = false,
  });

  /// Whole image (never cropped) over a blurred fill.
  Widget _buildTrackImage() {
    if (imagePath.startsWith("http") || imagePath.startsWith("data:image")) {
      return WholeImage.fromSource(imagePath, fallback: _errorImage());
    }
    if (imagePath.startsWith("assets/")) {
      return WholeImage(
        image: AssetImage(imagePath),
        errorBuilder: (_, __, ___) => _errorImage(),
      );
    }
    if (imagePath.startsWith("data:image")) {
      try {
        final base64Str = imagePath.split(",").last;
        final bytes = base64Decode(base64Str);

        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => _errorImage(),
        );
      } catch (_) {
        return _errorImage();
      }
    }

    if (imagePath.startsWith("http")) {
      return Image(image: WholeImage.network(imagePath),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _errorImage(),
      );
    }

    return Image.asset(
      imagePath,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => _errorImage(),
    );
  }

  /// Whole image fitted inside its box, no blur (route map cards).
  Widget _buildPlainImage() {
    final provider = imagePath.startsWith('assets/')
        ? AssetImage(imagePath) as ImageProvider
        : WholeImage.providerFor(imagePath);
    if (provider == null) return _errorImage();
    return Image(
      image: provider,
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _errorImage(),
    );
  }

  Widget _errorImage() {
    return Container(
      color: const Color(0xFFD94A4A),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image,
        color: Colors.white,
        size: 30,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (routeMapStyle) {
      return _RouteMapTrackCard(
        title: title,
        city: city,
        distance: distance,
        subtitle: subtitle,
        difficulty: difficulty,
        width: width,
        height: height,
        onTap: onTap,
        imageBuilder: _buildPlainImage,
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: Material(
        // color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              image: const DecorationImage(
                image: CachedNetworkImageProvider(
                    TrackImgs.trackCardBackground),
                fit: BoxFit.fitWidth,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: _buildTrackImage(),
                        ),

                        // overlay
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.08),
                          ),
                        ),

                        // Left chip
                        Positioned(
                          left: 12,
                          top: 12,
                          child: _SmallChip(
                            text: difficulty,
                          ),
                        ),

// Right chip
                        Positioned(
                          right: 12,
                          top: 12,
                          child: _SmallChip(
                            text: status,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                //  CONTENT
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _AssetIcon(
                              assetPath: "assets/icons-new/location.svg",
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: "Outfit",
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  height: 1, // 100% line height
                                  letterSpacing: 0,
                                  color:
                                      AppColors.textDark.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const _AssetIcon(
                              assetPath: "assets/icons-new/km.svg",
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              distance,
                              style: const TextStyle(
                                fontFamily: "Outfit",
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                height: 1.4, // 19.6 / 14
                                letterSpacing: 0,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: "Outfit",
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1, // 100% line height
                            letterSpacing: 0,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: "Outfit",
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 1.16, // 13.9441 / 12 ≈ 1.16
                            letterSpacing: 0,
                            color: AppColors.textDark.withValues(alpha: 0.7),
                          ),
                        ),
                        const Spacer(),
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
}

class _SmallChip extends StatelessWidget {
  final String text;

  const _SmallChip({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: const Color(0x26000000), // #000000 15%
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: "Outfit",
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1, // 100% line height
              letterSpacing: 0,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteMapTrackCard extends StatelessWidget {
  /// Most track maps are 2180x1416.
  static const double imageAspect = 1.54;

  final String title;
  final String city;
  final String distance;
  final String subtitle;
  final String difficulty;
  final double width;
  final double height;
  final VoidCallback? onTap;
  final Widget Function() imageBuilder;

  const _RouteMapTrackCard({
    required this.title,
    required this.city,
    required this.distance,
    required this.subtitle,
    required this.difficulty,
    required this.width,
    required this.height,
    required this.onTap,
    required this.imageBuilder,
  });

  @override
  Widget build(BuildContext context) {
    // Height follows the content: every card has the same image box (the
    // shape of most track maps), so all cards line up.
    return SizedBox(
      width: width,
      child: Material(
        // color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              image: const DecorationImage(
                image: CachedNetworkImageProvider(
                    TrackImgs.trackCardBackground),
                fit: BoxFit.cover,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: _RouteMapTrackCard.imageAspect,
                  child: Stack(
                    children: [
                      Positioned.fill(child: imageBuilder()),
                      Positioned(
                        top: 18,
                        right: 12,
                        child: _SmallChip(text: difficulty),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: "Outfit",
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: "Outfit",
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 1.16,
                          color: Colors.black.withValues(alpha: .7),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const _AssetIcon(
                            assetPath: "assets/icons-new/location.svg",
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            city,
                            style: TextStyle(
                              fontFamily: "Outfit",
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 1.25,
                              color: Colors.black.withValues(alpha: .8),
                            ),
                          ),
                          const SizedBox(width: 14),
                          const _AssetIcon(
                            assetPath: "assets/icons-new/km.svg",
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            distance,
                            style: const TextStyle(
                              fontFamily: "Outfit",
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 1.25,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssetIcon extends StatelessWidget {
  final String assetPath;
  final double size;

  const _AssetIcon({
    required this.assetPath,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    if (assetPath.endsWith('.svg')) {
      return SvgPicture.asset(assetPath, width: size, height: size);
    }
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) {
        return Icon(Icons.image, size: size, color: Colors.black54);
      },
    );
  }
}
