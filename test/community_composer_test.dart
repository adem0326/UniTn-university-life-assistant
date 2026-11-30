import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/community/data/community_service.dart';
import 'package:uni_tn/features/community/presentation/pages/community_feed_page.dart';

void main() {
  testWidgets('CommunityPostComposer lays out in a bounded width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 700,
              child: SingleChildScrollView(
                child: CommunityPostComposer(
                  service: CommunityService(),
                  initialType: 'Discussion',
                  onCancel: () {},
                  onPublished: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create post'), findsOneWidget);
    expect(find.byKey(const Key('post_text_field')), findsOneWidget);
    expect(find.byKey(const Key('publish_community_post')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
