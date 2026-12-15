import 'package:adcc/shared/widgets/otp_input_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<TextEditingController> pumpField(
    WidgetTester tester, {
    ValueChanged<String>? onCompleted,
  }) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: OtpInputField(
              controller: controller,
              onCompleted: onCompleted,
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  testWidgets('typing fills boxes and backspace clears the last digit',
      (tester) async {
    final controller = await pumpField(tester);

    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    expect(controller.text, '123');
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    // Backspace = text shrinks by one character.
    await tester.enterText(find.byType(TextField), '12');
    await tester.pump();
    expect(controller.text, '12');
    expect(find.text('3'), findsNothing);
  });

  testWidgets('pasting a full code replaces partial input and completes',
      (tester) async {
    String? completed;
    final controller =
        await pumpField(tester, onCompleted: (code) => completed = code);

    await tester.enterText(find.byType(TextField), '12');
    // Paste "Your code is 654321" after the existing digits.
    await tester.enterText(find.byType(TextField), '12Your code is 654321');
    await tester.pump();

    expect(controller.text, '654321');
    expect(completed, '654321');
  });

  testWidgets('non-digits are dropped and length is capped', (tester) async {
    final controller = await pumpField(tester);

    await tester.enterText(find.byType(TextField), '9a8-7 6543210');
    await tester.pump();

    expect(controller.text, '987654');
  });
}
