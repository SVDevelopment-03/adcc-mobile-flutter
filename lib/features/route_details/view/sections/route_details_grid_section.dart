import 'package:flutter/material.dart';
import 'package:adcc/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

class RouteDetailsGridSection extends StatelessWidget {
  final Map<String, String> routeDetails;

  const RouteDetailsGridSection({
    super.key,
    required this.routeDetails,
  });

  /// One consistent outline icon set for all detail cards.
  static const Map<String, IconData> _detailIcons = {
    'distance': Icons.straighten_rounded,
    'elevation': Icons.terrain_rounded,
    'type': Icons.alt_route_rounded,
    'avg_time': Icons.timer_outlined,
    'pace': Icons.speed_rounded,
  };

  /// Track screen accent (matches the green facility cards).
  static const Color iconColor = Color(0xFF019839);

  IconData _iconForLabel(String label) {
    return _detailIcons[label] ?? Icons.route_rounded;
  }

  String _labelForKey(BuildContext context, String key) {
    final loc = AppLocalizations.of(context)!;
    switch (key) {
      case 'distance':
        return loc.distance;
      case 'elevation':
        return loc.elevation;
      case 'type':
        return loc.type_label;
      case 'avg_time':
        return loc.avg_time;
      case 'pace':
        return loc.pace;
      default:
        return key;
    }
  }

  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final entries = routeDetails.entries
        .where((e) => e.value.trim().isNotEmpty && e.value.trim() != '—')
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    // Rows of three equal tiles; each row as tall as its tallest value.
    final rows = <List<MapEntry<String, String>>>[];
    for (var i = 0; i < entries.length; i += 3) {
      rows.add(entries.sublist(i, i + 3 > entries.length ? entries.length : i + 3));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.trackDetails,
            style: const TextStyle(
              // Same as the event page section headings.
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) const SizedBox(height: _gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < 3; c++) ...[
                    if (c > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: c < rows[r].length
                          ? _RouteDetailCard(
                              icon: _iconForLabel(rows[r][c].key),
                              label: _labelForKey(context, rows[r][c].key),
                              value: rows[r][c].value,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteDetailCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _RouteDetailCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: RouteDetailsGridSection.iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: "Outfit",
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF6A7282),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: "Outfit",
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: Color(0XFF1A1C20),
            ),
          ),
        ],
      ),
    );
  }
}
