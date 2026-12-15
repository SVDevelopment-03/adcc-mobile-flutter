import 'package:flutter/material.dart';
import 'package:adcc/features/event_details/view/sections/event_image_banner.dart';

/// Track cover image. Shown whole (never cropped), sized to the image's own
/// shape like the event page banner.
class RouteHeaderSection extends StatelessWidget {
  final String imagePath;
  final VoidCallback onBack;

  const RouteHeaderSection({
    super.key,
    required this.imagePath,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: EventImageBanner(
        imagePath: imagePath,
        onBackTap: onBack,
        borderRadius: 10,
        backIconColor: const Color(0xFFF09902),
      ),
    );
  }
}
