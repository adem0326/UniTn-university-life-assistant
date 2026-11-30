import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uni_tn/main.dart';
import 'package:uni_tn/features/community/presentation/pages/community_feed_page.dart';
import 'package:uni_tn/features/study_groups/presentation/pages/study_groups_page.dart';
import 'package:uni_tn/features/marketplace/presentation/pages/marketplace_page.dart';
import 'package:uni_tn/features/ai_assistant/presentation/pages/ai_study_assistant_page.dart';
import 'package:uni_tn/features/messaging/presentation/pages/conversations_page.dart';
import 'package:uni_tn/shared/navigation/app_shell.dart';
import 'package:uni_tn/features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'package:uni_tn/features/lost_and_found/presentation/pages/lost_and_found_page.dart';
import 'package:uni_tn/features/events/presentation/pages/events_page.dart';
import 'package:uni_tn/features/planner/data/planner_event.dart';
import 'package:uni_tn/features/planner/data/planner_service.dart';
import 'package:uni_tn/features/planner/presentation/pages/academic_planner_page.dart';

void main() {
  testWidgets('App opens on the login interface', (tester) async {
    await tester.pumpWidget(const SmartCampusApp());
    await tester.pump();

    expect(find.text('SmartCampus'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('Login navigates to signup and forgot password', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SmartCampusApp());

    final createAccount = find.byKey(const Key('create_account_button'));
    await tester.ensureVisible(createAccount);
    await tester.tap(createAccount);
    await tester.pumpAndSettle();
    expect(find.text('Join SmartCampus'), findsOneWidget);

    await tester.ensureVisible(find.text('Already have an account? Log in'));
    await tester.tap(find.text('Already have an account? Log in'));
    await tester.pumpAndSettle();
    final forgotPassword = find.byKey(const Key('forgot_password_button'));
    await tester.ensureVisible(forgotPassword);
    await tester.tap(forgotPassword);
    await tester.pumpAndSettle();
    expect(find.text('Reset password'), findsOneWidget);
  });

  testWidgets('Login opens profile and profile edit/logout work', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SmartCampusApp());

    await tester.ensureVisible(find.byKey(const Key('login_button')));
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
    expect(find.text('Alex Morgan'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('edit_profile_button')));
    await tester.tap(find.byKey(const Key('edit_profile_button')));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_page')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Community feed has no mock posts', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: ThemeData(), home: const CommunityFeedPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Community'), findsOneWidget);
    expect(
      find.text('Sign in to view and post in the community.'),
      findsOneWidget,
    );
    expect(find.text('Elena Rostova'), findsNothing);
    expect(find.text('Marcus Chen'), findsNothing);
  });

  testWidgets('Login opens home dashboard', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const SmartCampusApp());

    await tester.ensureVisible(find.byKey(const Key('login_button')));
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pumpAndSettle();

    expect(find.text('Good morning, Alex'), findsOneWidget);
    expect(find.text('Campus Quick Access'), findsOneWidget);
    final studyGroups = tester.getRect(
      find.byKey(const Key('quick_access_Study Groups')),
    );
    final resources = tester.getRect(
      find.byKey(const Key('quick_access_Resources')),
    );
    final marketplace = tester.getRect(
      find.byKey(const Key('quick_access_Marketplace')),
    );
    final events = tester.getRect(find.byKey(const Key('quick_access_Events')));
    final lostAndFound = tester.getRect(
      find.byKey(const Key('quick_access_Lost & Found')),
    );
    final bookmarks = tester.getRect(
      find.byKey(const Key('quick_access_Bookmarks')),
    );
    expect(resources.left, greaterThan(studyGroups.left));
    expect(marketplace.left, greaterThan(resources.left));
    expect(events.top, greaterThan(studyGroups.top));
    expect(lostAndFound.top, events.top);
    expect(bookmarks.top, events.top);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text("Today's Timeline"), findsOneWidget);
  });

  testWidgets('Study groups have no mock data', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: StudyGroupsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Study Groups'), findsOneWidget);
    expect(
      find.text('Sign in to discover and join study groups.'),
      findsOneWidget,
    );
    expect(find.text('Distributed Systems Study Circle'), findsNothing);
    expect(find.text('CS161 Midterm Prep'), findsNothing);
  });

  testWidgets('Marketplace shows Firestore state instead of mock products', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: MarketplacePage()));
    await tester.pumpAndSettle();

    expect(find.text('Marketplace'), findsOneWidget);
    expect(find.text('Unable to load marketplace products.'), findsOneWidget);
    expect(find.text('Calculus textbook'), findsNothing);
    expect(find.text('Elena Rostova'), findsNothing);

    await tester.tap(find.byKey(const Key('publish_marketplace_item')));
    await tester.pumpAndSettle();
    expect(find.text('Publish item'), findsWidgets);
    expect(find.byKey(const Key('item_title_field')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('add_photo_button')));
    await tester.tap(find.byKey(const Key('add_photo_button')));
    await tester.pumpAndSettle();
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
  });

  testWidgets('AI study assistant interface opens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AiStudyAssistantPage()));

    expect(find.text('AI Assistant'), findsOneWidget);
    expect(find.text('Welcome to SmartCampus AI Assist'), findsOneWidget);
    expect(find.byKey(const Key('ai_prompt_field')), findsOneWidget);
  });

  testWidgets('Messaging list and private chat open', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: ConversationsPage()));

    expect(find.text('Elena Rostova'), findsOneWidget);
    await tester.tap(find.text('Elena Rostova'));
    await tester.pumpAndSettle();
    expect(find.text('Write a message...'), findsOneWidget);
    expect(find.byKey(const Key('chat_message_field')), findsOneWidget);
  });

  testWidgets('Bottom navigation switches main sections', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    expect(find.text('Good morning, Alex'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_community')));
    await tester.pumpAndSettle();
    expect(find.text('Community'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_planner')));
    await tester.pumpAndSettle();
    expect(find.text('Academic Planner'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
    expect(find.text('Alex Morgan'), findsOneWidget);
  });

  testWidgets(
    'Planner saves items through its service and supports views and filters',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = _FakePlannerService();
      await tester.pumpWidget(
        MaterialApp(home: AcademicPlannerPage(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Firestore midterm revision'), findsWidgets);
      expect(find.byKey(const Key('planner_view_Agenda')), findsOneWidget);

      await tester.tap(find.byKey(const Key('planner_add_event')));
      await tester.pumpAndSettle();
      expect(find.text('Add planner item'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('planner_event_title')),
        'Review lecture notes',
      );
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('planner_event_save')));
      await tester.tap(find.byKey(const Key('planner_event_save')));
      await tester.pumpAndSettle();
      expect(service.createdTitles, contains('Review lecture notes'));

      final completion = find.byKey(const Key('planner_complete_seed-1'));
      await tester.ensureVisible(completion);
      await tester.pumpAndSettle();
      await tester.tap(completion);
      await tester.pumpAndSettle();
      expect(service.completedIds, contains('seed-1'));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
      await tester.pumpAndSettle();
      final agendaView = find.byKey(const Key('planner_view_Agenda'));
      await tester.ensureVisible(agendaView);
      await tester.pumpAndSettle();
      await tester.tap(agendaView);
      await tester.pumpAndSettle();
      final examsFilter = find.text('Exams');
      await tester.ensureVisible(examsFilter);
      await tester.pumpAndSettle();
      await tester.tap(examsFilter);
      await tester.pumpAndSettle();
      expect(find.text('Firestore midterm revision'), findsWidgets);

      final allFilter = find.text('All');
      await tester.ensureVisible(allFilter);
      await tester.pumpAndSettle();
      await tester.tap(allFilter);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
      await tester.pumpAndSettle();
      final monthView = find.byKey(const Key('planner_view_Month'));
      await tester.ensureVisible(monthView);
      await tester.pumpAndSettle();
      await tester.tap(monthView);
      await tester.pumpAndSettle();
      final today = DateTime.now();
      expect(
        find.byKey(Key('planner_month_date_1_${today.month}')),
        findsOneWidget,
      );

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
      await tester.pumpAndSettle();
      final weekView = find.byKey(const Key('planner_view_Week'));
      await tester.ensureVisible(weekView);
      await tester.pumpAndSettle();
      await tester.tap(weekView);
      await tester.pumpAndSettle();
      final nextWeek = find.byKey(const Key('planner_next_week'));
      await tester.ensureVisible(nextWeek);
      await tester.pumpAndSettle();
      await tester.tap(nextWeek);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Bookmarks has no mock items', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: BookmarksPage()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to view your saved items.'), findsOneWidget);
    expect(find.text('Elena Rostova'), findsNothing);
    expect(find.text('Calculus textbook'), findsNothing);
  });

  testWidgets('Lost and Found shows Firestore state instead of mock items', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: LostAndFoundPage()));
    await tester.pumpAndSettle();

    expect(find.text('Lost & Found'), findsOneWidget);
    expect(
      find.text('Unable to load Lost & Found announcements.'),
      findsOneWidget,
    );
    expect(find.text('Blue water bottle'), findsNothing);
    expect(find.text('Student ID card'), findsNothing);

    await tester.tap(find.byKey(const Key('report_lost_found_item')));
    await tester.pumpAndSettle();
    expect(find.text('Report an item'), findsOneWidget);
    expect(find.byKey(const Key('lost_found_title_field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('add_photo_button')));
    await tester.pumpAndSettle();
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
  });

  testWidgets('Events and announcements show Firestore state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: EventsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Events & Announcements'), findsOneWidget);
    expect(find.text('Unable to load events.'), findsOneWidget);
    expect(find.text('No upcoming events yet.'), findsNothing);

    await tester.tap(find.text('Announcements'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to load announcements.'), findsOneWidget);
    expect(find.text('No announcements yet.'), findsNothing);
  });
}

class _FakePlannerService extends PlannerService {
  _FakePlannerService()
    : _events = [
        PlannerEvent(
          id: 'seed-1',
          title: 'Firestore midterm revision',
          type: 'Exam',
          location: 'Library',
          start: DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
            10,
          ),
        ),
      ];

  List<PlannerEvent> _events;
  final List<String> createdTitles = <String>[];
  final List<String> completedIds = <String>[];

  @override
  String? get currentUserId => 'test-uid';

  @override
  Stream<List<PlannerEvent>> watchEvents(String uid) => Stream.value(_events);

  @override
  Future<void> createEvent(
    String uid, {
    required String title,
    required String type,
    required String location,
    required DateTime start,
    DateTime? end,
  }) async {
    createdTitles.add(title);
    _events = [
      ..._events,
      PlannerEvent(
        id: 'created-${createdTitles.length}',
        title: title,
        type: type,
        location: location,
        start: start,
        end: end,
      ),
    ];
  }

  @override
  Future<void> setCompleted(String uid, String eventId, bool completed) async {
    if (completed) completedIds.add(eventId);
    _events = [
      for (final event in _events)
        event.id == eventId
            ? PlannerEvent(
                id: event.id,
                title: event.title,
                type: event.type,
                location: event.location,
                start: event.start,
                end: event.end,
                isCompleted: completed,
              )
            : event,
    ];
  }
}
