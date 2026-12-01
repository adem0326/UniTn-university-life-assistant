import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // [Data/Firebase] Firebase core package
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/resources/presentation/pages/resources_page.dart';
import 'shared/navigation/app_shell.dart';
import 'features/ai_assistant/presentation/pages/ai_study_assistant_page.dart';
import 'features/community/presentation/pages/community_feed_page.dart';
import 'features/home/presentation/pages/home_dashboard_page.dart';
import 'features/profile/presentation/pages/edit_profile_page.dart';
import 'features/profile/presentation/pages/profile_page.dart';
import 'features/marketplace/presentation/pages/marketplace_page.dart';
import 'features/planner/presentation/pages/academic_planner_page.dart';
import 'features/bookmarks/presentation/pages/bookmarks_page.dart';
import 'features/messaging/presentation/pages/conversations_page.dart';
import 'features/study_groups/presentation/pages/study_groups_page.dart';
import 'features/lost_and_found/presentation/pages/lost_and_found_page.dart';
import 'features/events/presentation/pages/events_page.dart';
import 'features/notifications/presentation/pages/notifications_page.dart';
import 'firebase_options.dart';

/// [Dart Concept: Asynchronous Function + try/catch]
/// The main entry point of the Flutter application. It initializes Firebase asynchronously.
void main() async {
  // Ensure Flutter binding is initialized for async platform calls
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase connection with platform-specific options
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  runApp(const SmartCampusApp());
}

/// [Flutter Concept: StatelessWidget]
/// Root application widget configuring global MaterialApp, ThemeData, and named Routes.
class SmartCampusApp extends StatelessWidget {
  const SmartCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCampus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light, // [Flutter Concept: ThemeData] Applied globally
      home: const LoginPage(),
      // [Flutter Concept: Routes] Named route definitions for navigation
      routes: {
        '/app': (_) => const AppShell(),
        '/profile': (_) => const ProfilePage(),
        '/profile/edit': (_) => const EditProfilePage(),
        '/resources': (_) => const ResourcesPage(),
        '/profile/create': (_) => const EditProfilePage(creatingProfile: true),
        '/community': (_) => const CommunityFeedPage(),
        '/home': (_) => const HomeDashboardPage(),
        '/study-groups': (_) => const StudyGroupsPage(),
        '/marketplace': (_) => const MarketplacePage(),
        '/planner': (_) => const AcademicPlannerPage(),
        '/bookmarks': (_) => const BookmarksPage(),
        '/ai-assistant': (_) => const AiStudyAssistantPage(),
        '/messages': (_) => const ConversationsPage(),
        '/lost-and-found': (_) => const LostAndFoundPage(),
        '/events': (_) => const EventsPage(),
        '/notifications': (_) => const NotificationsPage(),
      },
    );
  }
}
