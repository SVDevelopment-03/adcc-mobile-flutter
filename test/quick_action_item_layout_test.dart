import 'package:adcc/features/home/view/quick_action_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const labels = [
    'Community', 'Tracks', 'Challenges', 'Events',
    'Bike Experience', 'Ride Feed', 'Club Store',
    'تجربة الدراجة الهوائية',
  ];

  for (final width in [320.0, 360.0, 411.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('quick actions fit at width $width, text scale $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  childAspectRatio: 79 / 108,
                  mainAxisSpacing: 11,
                  crossAxisSpacing: 8,
                  children: [
                    for (final l in labels)
                      QuickActionItem(
                        title: l,
                        imagePath: 'assets/icons/bike_experience.gif',
                        iconSize: 42,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
