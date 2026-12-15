import 'package:adcc/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class RouteFacilitiesSection extends StatelessWidget {
  final List<Map<String, dynamic>> facilities;

  const RouteFacilitiesSection({
    super.key,
    required this.facilities,
  });

  @override
  Widget build(BuildContext context) {
    if (facilities.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.facilities,
            style: const TextStyle(
              // Same as the event page section headings.
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _FacilityCard.height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: facilities.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final facility = facilities[index];
                return _FacilityCard(
                  iconPath: (facility['icon'] as String?)?.trim() ?? '',
                  label: (facility['label'] as String?)?.trim() ?? '',
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FacilityCard extends StatelessWidget {
  final String iconPath;
  final String label;

  const _FacilityCard({
    required this.iconPath,
    required this.label,
  });

  static const double width = 90;
  static const double height = 88;
  static const double _iconSize = 24;

  Widget _fallbackIcon() => const Icon(
        Icons.check_circle_outline,
        size: _iconSize,
        color: Color(0xFF2E9D63),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3BCC7E),
            Color(0xFFFFFFFF),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Same spot in every card, whatever the label length. The badge
          // also hides the white square some uploaded icons have.
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: iconPath.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: iconPath,
                    width: _iconSize,
                    height: _iconSize,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => _fallbackIcon(),
                  )
                : _fallbackIcon(),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: "Outfit",
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.15,
                  color: AppColors.charcoal,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
