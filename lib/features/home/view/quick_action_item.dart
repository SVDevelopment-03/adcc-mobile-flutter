import 'dart:math' as math;

import 'package:flutter/material.dart';

class QuickActionItem extends StatelessWidget {
  final String title;
  final String imagePath;
  final double iconSize;
  final double iconOffsetY;
  final VoidCallback? onTap;

  const QuickActionItem({
    super.key,
    required this.title,
    required this.imagePath,
    this.iconSize = 32,
    this.iconOffsetY = 0,
    this.onTap,
  });

  /// Size of the icon circle in the original design (tile ~79px wide).
  static const double _designCircle = 50.31;

  @override
  Widget build(BuildContext context) {
    // Cap system font scaling so long labels ("Bike Experience", Arabic
    // labels) can't push the tile content out of its fixed grid cell.
    final textScaler = MediaQuery.textScalerOf(context)
        .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.15);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0x330359E8)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Shrink the circle (and icon) on narrow screens; never grow past
            // the design size. Leave at least ~45% of the height for the label.
            final circle = math.min(
              _designCircle,
              math.min(constraints.maxWidth * 0.7,
                  constraints.maxHeight * 0.55),
            );
            final scale = circle / _designCircle;
            final gap = math.max(4.0, 10 * scale);

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: circle,
                  height: circle,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD8E5FB),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, iconOffsetY * scale),
                      child: Image.asset(
                        imagePath,
                        width: iconSize * scale,
                        height: iconSize * scale,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: gap),
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textScaler: textScaler,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.9,
                      fontWeight: FontWeight.w400,
                      height: 1.15,
                      letterSpacing: 0.1,
                      color: Color(0xFF000000),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
