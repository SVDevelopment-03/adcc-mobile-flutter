import 'package:flutter/material.dart';

class RouteDescriptionSection extends StatelessWidget {
  final String description;

  const RouteDescriptionSection({
    super.key,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // No heading; same text style as the event page description.
      child: Text(
        description,
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.35,
          letterSpacing: 0,
          color: Color(0XFF1A1C20),
        ),
      ),
    );
  }
}
