import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/shared/widgets/date_picker_field.dart';

void main() {
  testWidgets('opens a calendar and fills the selected ISO date', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatePickerFormField(
            fieldKey: const Key('test_date_field'),
            controller: controller,
            labelText: 'Date',
            initialDate: DateTime(2026, 11, 30),
            firstDate: DateTime(2026),
            lastDate: DateTime(2027),
          ),
        ),
      ),
    );

    final field = find.byKey(const Key('test_date_field'));
    expect(field, findsOneWidget);
    final editable = tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    expect(editable.readOnly, isTrue);

    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(controller.text, '2026-11-30');
  });

  testWidgets('opens a time picker and can clear an optional date', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatePickerFormField(
            fieldKey: const Key('test_optional_date_field'),
            controller: controller,
            labelText: 'Date (optional)',
            initialDate: DateTime(2026, 11, 30, 9, 30),
            firstDate: DateTime(2026),
            lastDate: DateTime(2027),
            includeTime: true,
            clearable: true,
            clearButtonKey: const Key('test_date_clear'),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('test_optional_date_field')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(controller.text, '2026-11-30 09:30');

    final clear = find.byKey(const Key('test_date_clear'));
    expect(clear, findsOneWidget);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
  });
}
