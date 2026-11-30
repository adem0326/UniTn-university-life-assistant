import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/notification_bell_button.dart';
import '../../../auth/presentation/pages/login_page.dart';
import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _deadlineAlerts = true;
  bool _aiSuggestions = true;
  bool _mentions = true;
  bool _emergencyNotices = true;
  bool _biometricLock = true;

  @override
  Widget build(BuildContext context) {
    String? uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      key: const Key('profile_page'),
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          NotificationBellButton(
            uid: uid,
            buttonKey: const Key('profile_notifications_button'),
            onPressed: () {
              Navigator.of(context).pushNamed('/notifications');
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: uid != null
            ? FirebaseFirestore.instance.collection('users').doc(uid).snapshots()
            : const Stream.empty(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.hasData && snapshot.data!.exists
              ? snapshot.data!.data() as Map<String, dynamic>
              : {
            'fullName': 'Student',
            'university': 'University',
            'fieldOfStudy': 'Computer Science',
            'academicLevel': 'Junior',
            'bio': 'Welcome to SmartCampus!',
            'photoUrl': null,
          };

          String fullName = data['fullName'] ?? 'Student';
          String university = data['university'] ?? 'University';
          String field = data['fieldOfStudy'] ?? 'Computer Science';
          String level = data['academicLevel'] ?? 'Junior';
          String bio = data['bio'] ?? '';
          String? photoUrl = data['photoUrl'];

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: AppColors.primaryContainer,
                            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                            child: photoUrl == null
                                ? const Icon(Icons.person, size: 52, color: AppColors.primary)
                                : null,
                          ),
                          Positioned(
                            right: -2,
                            bottom: 0,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const EditProfilePage(),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 16,
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        fullName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$university • $field (B.S.)',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$level • Fall 2026',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        bio,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        key: const Key('edit_profile_button'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EditProfilePage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit profile'),
                      ),
                    ],
                  ),
                ),
              ),              const SizedBox(height: 16),

              // Clean, easy-to-understand Account Details Card (Real Firestore Data)
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Account & Academic Info',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.email_outlined, color: AppColors.primary),
                        title: const Text('University Email'),
                        subtitle: Text(FirebaseAuth.instance.currentUser?.email ?? 'Not available'),
                      ),
                      Divider(height: 1, color: AppColors.surfaceSoft),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.school_outlined, color: AppColors.primary),
                        title: const Text('University'),
                        subtitle: Text(university),
                      ),
                      Divider(height: 1, color: AppColors.surfaceSoft),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.book_outlined, color: AppColors.primary),
                        title: const Text('Field of Study'),
                        subtitle: Text(field),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('logout_button'),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                          (route) => false,
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: Color(0xFFFECACA)),
                ),
                child: const Text('Log out'),
              ),
            ],
          );
        },
      ),
    );
  }
}



