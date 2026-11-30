import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/campus_profile_service.dart';
import '../../../../shared/widgets/notification_bell_button.dart';
import '../../../bookmarks/presentation/pages/bookmarks_page.dart';
import '../../../community/data/community_post.dart';
import '../../../community/data/community_service.dart';
import '../../../community/presentation/pages/community_feed_page.dart';
import '../../../events/data/announcement.dart';
import '../../../events/data/announcement_service.dart';
import '../../../events/data/campus_event.dart';
import '../../../events/data/event_service.dart';
import '../../../events/presentation/pages/events_page.dart';
import '../../../lost_and_found/presentation/pages/lost_and_found_page.dart';
import '../../../marketplace/data/marketplace_product.dart';
import '../../../marketplace/data/marketplace_service.dart';
import '../../../marketplace/presentation/pages/marketplace_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../study_groups/presentation/pages/study_groups_page.dart';

class HomeDashboardPage extends StatelessWidget {
  const HomeDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    String? uid = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<DocumentSnapshot>(
      stream: uid != null
          ? FirebaseFirestore.instance.collection('users').doc(uid).snapshots()
          : const Stream.empty(),
      builder: (context, snapshot) {
        final data = snapshot.hasData && snapshot.data!.exists
            ? snapshot.data!.data() as Map<String, dynamic>
            : {
                'fullName': 'Student',
                'university': 'University',
                'fieldOfStudy': 'Computer Science',
                'academicLevel': 'Junior',
                'photoUrl': null,
              };

        String fullName = data['fullName'] ?? 'Student';
        String university = data['university'] ?? 'University';
        String field = data['fieldOfStudy'] ?? 'Computer Science';
        String level = data['academicLevel'] ?? 'Junior';
        String? photoUrl = data['photoUrl'];

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SmartCampus',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('Home'),
              ],
            ),
            actions: [
              NotificationBellButton(
                uid: uid,
                buttonKey: const Key('home_notifications_button'),
                onPressed: () {
                  Navigator.of(context).pushNamed('/notifications');
                },
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProfilePage(),
                      ),
                    );
                  },
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryContainer,
                    backgroundImage: photoUrl != null
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl == null
                        ? const Icon(
                            Icons.person,
                            color: AppColors.primary,
                            size: 20,
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Text(
                'Good morning, $fullName',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '$university • $field ($level)',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              _AnnouncementBanner(service: AnnouncementService()),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _CountMetric<CommunityPost>(
                      icon: Icons.forum_outlined,
                      stream: CommunityService().watchPosts(),
                      label: 'Community posts',
                      countBuilder: (posts) => posts.length,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CountMetric<MarketplaceProduct>(
                      icon: Icons.storefront_outlined,
                      stream: MarketplaceService().watchProducts(),
                      label: 'Marketplace items',
                      countBuilder: (items) => items.length,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CountMetric<CampusEvent>(
                      icon: Icons.event_outlined,
                      stream: EventService().watchEvents(),
                      label: 'Upcoming events',
                      countBuilder: (events) =>
                          events.where((event) => event.isUpcoming).length,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Campus Quick Access',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.08,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _HubTile(
                    icon: Icons.groups_outlined,
                    label: 'Study Groups',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const StudyGroupsPage(),
                        ),
                      );
                    },
                  ),
                  _HubTile(
                    icon: Icons.folder_open_outlined,
                    label: 'Resources',
                    onTap: () {
                      Navigator.of(context).pushNamed('/resources');
                    },
                  ),
                  _HubTile(
                    icon: Icons.storefront_outlined,
                    label: 'Marketplace',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MarketplacePage(),
                        ),
                      );
                    },
                  ),
                  _HubTile(
                    icon: Icons.calendar_month_outlined,
                    label: 'Events',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const EventsPage(),
                        ),
                      );
                    },
                  ),
                  _HubTile(
                    icon: Icons.travel_explore_outlined,
                    label: 'Lost & Found',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LostAndFoundPage(),
                        ),
                      );
                    },
                  ),
                  _HubTile(
                    icon: Icons.bookmark_border,
                    label: 'Bookmarks',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BookmarksPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              StreamBuilder<List<CampusEvent>>(
                stream: EventService().watchEvents(),
                builder: (context, snapshot) {
                  final events = (snapshot.data ?? const <CampusEvent>[])
                      .where((event) => event.isUpcoming)
                      .take(3)
                      .toList(growable: false);
                  final countLabel = snapshot.hasData
                      ? '${events.length} items'
                      : '—';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Today's Timeline",
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              countLabel,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const _InlineLoading()
                      else if (snapshot.hasError)
                        const _InlineError(message: 'Could not load events.')
                      else if (events.isEmpty)
                        const _InlineEmpty(message: 'No upcoming events yet.')
                      else
                        for (final event in events) ...[
                          _TimelineCard(
                            time: event.startTime.isEmpty
                                ? 'TBA'
                                : event.startTime,
                            title: event.title,
                            subtitle: event.location,
                            color: AppColors.primary,
                            trailing: event.category,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EventDetailPage(event: event),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<MarketplaceProduct>>(
                stream: MarketplaceService().watchProducts(),
                builder: (context, snapshot) {
                  final products =
                      snapshot.data ?? const <MarketplaceProduct>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recommended for You',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const _InlineLoading()
                      else if (snapshot.hasError)
                        const _InlineError(
                          message: 'Could not load marketplace items.',
                        )
                      else if (products.isEmpty)
                        const _InlineEmpty(message: 'No products listed yet.')
                      else
                        Card(
                          child: ListTile(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => MarketplaceDetailPage(
                                    item: products.first,
                                  ),
                                ),
                              );
                            },
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.shopping_bag_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              products.first.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${products.first.priceLabel} • ${products.first.sellerName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(
                              Icons.open_in_new,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<CommunityPost>>(
                stream: CommunityService().watchPosts().map(
                  (posts) => posts.take(1).toList(growable: false),
                ),
                builder: (context, snapshot) {
                  final posts = snapshot.data ?? const <CommunityPost>[];
                  final post = posts.isEmpty ? null : posts.first;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Community Pulse',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const CommunityFeedPage(),
                                    ),
                                  );
                                },
                                child: const Text('View All'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            const _InlineLoading()
                          else if (snapshot.hasError)
                            const _InlineError(
                              message: 'Could not load community posts.',
                            )
                          else if (post == null)
                            const _InlineEmpty(message: 'No posts yet.')
                          else ...[
                            Text(
                              post.authorName.isEmpty
                                  ? 'Student'
                                  : post.authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              post.content.length > 140
                                  ? '${post.content.substring(0, 140)}...'
                                  : post.content,
                            ),
                            if (CampusProfileService.isUsableImageUrl(
                              post.imageUrl,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    post.imageUrl!,
                                    height: 140,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(Icons.favorite_border, size: 18),
                                const SizedBox(width: 5),
                                Text('${post.likesCount}'),
                                const SizedBox(width: 16),
                                const Icon(Icons.chat_bubble_outline, size: 18),
                                const SizedBox(width: 5),
                                Text('${post.commentsCount}'),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnnouncementBanner extends StatelessWidget {
  const _AnnouncementBanner({required this.service});

  final AnnouncementService service;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Announcement>>(
      stream: service.watchAnnouncements(),
      builder: (context, snapshot) {
        final announcements = snapshot.data ?? const <Announcement>[];
        Announcement? announcement;
        for (final item in announcements) {
          if (item.isImportant) {
            announcement = item;
            break;
          }
        }
        announcement ??= announcements.isEmpty ? null : announcements.first;

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFF1D4ED8)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.surface,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      announcement == null
                          ? 'CAMPUS UPDATES'
                          : announcement.isImportant
                          ? 'IMPORTANT ANNOUNCEMENT'
                          : 'LATEST ANNOUNCEMENT',
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      announcement?.title ?? 'No announcements yet',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      announcement == null
                          ? 'New university updates will appear here.'
                          : '${announcement.university.isEmpty ? 'Campus' : announcement.university} • ${_formatTimestamp(announcement.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (announcement != null)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AnnouncementDetailPage(announcement: announcement!),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Read'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CountMetric<T> extends StatelessWidget {
  const _CountMetric({
    required this.icon,
    required this.stream,
    required this.label,
    required this.countBuilder,
  });

  final IconData icon;
  final Stream<List<T>> stream;
  final String label;
  final int Function(List<T>) countBuilder;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<T>>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.hasData ? countBuilder(snapshot.data!) : 0;
        return _MetricCard(
          icon: icon,
          value: snapshot.hasData ? '$count' : '—',
          label: label,
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: Key('quick_access_$label'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.time,
    required this.title,
    required this.subtitle,
    required this.color,
    this.trailing,
    this.onTap,
  });

  final String time;
  final String title;
  final String subtitle;
  final Color color;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 64,
                child: Text(
                  time,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          if (trailing != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                trailing!,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineLoading extends StatelessWidget {
  const _InlineLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.danger),
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

String _formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'Recently';
  final date = timestamp.toDate();
  final difference = DateTime.now().difference(date);
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';
  return '${date.day}/${date.month}/${date.year}';
}
