import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/home/presentation/pages/home_dashboard_page.dart';

void main() {
  testWidgets('Home dashboard does not show a back button', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: HomeDashboardPage()));
    await tester.pumpAndSettle();

    expect(find.text('SmartCampus'), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
    expect(appBar.automaticallyImplyLeading, isFalse);
    expect(find.byTooltip('Back'), findsNothing);
  });
}
