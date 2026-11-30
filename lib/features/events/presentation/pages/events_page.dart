import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/campus_profile_service.dart';
import '../../../../shared/widgets/bookmark_button.dart';
import '../../../../shared/widgets/date_picker_field.dart';
import '../../../../shared/widgets/photo_attachment_picker.dart';
import '../../../bookmarks/data/bookmark_item.dart';
import '../../data/announcement.dart';
import '../../data/announcement_service.dart';
import '../../data/campus_event.dart';
import '../../data/event_service.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key, this.eventService, this.announcementService});

  final EventService? eventService;
  final AnnouncementService? announcementService;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );
  late final EventService _eventService = widget.eventService ?? EventService();
  late final AnnouncementService _announcementService =
      widget.announcementService ?? AnnouncementService();

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openComposer() async {
    if (_tabController.index == 0) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _EventComposerSheet(service: _eventService),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) =>
            _AnnouncementComposerSheet(service: _announcementService),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Events & Announcements'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Events'),
            Tab(text: 'Announcements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _EventsTab(service: _eventService),
          _AnnouncementsTab(service: _announcementService),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('create_event_item'),
        onPressed: _openComposer,
        icon: const Icon(Icons.add),
        label: AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) => Text(
            _tabController.index == 0 ? 'Create event' : 'New announcement',
          ),
        ),
      ),
    );
  }
}

class _EventsTab extends StatefulWidget {
  const _EventsTab({required this.service});

  final EventService service;

  @override
  State<_EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<_EventsTab> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: widget.service.authStateChanges,
      builder: (context, authSnapshot) {
        final uid = authSnapshot.data?.uid;
        return StreamBuilder<List<CampusEvent>>(
          key: ValueKey<int>(_attempt),
          stream: widget.service.watchEvents(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _ErrorState(
                message: 'Unable to load events.',
                onRetry: () => setState(() => _attempt++),
              );
            }

            final events = (snapshot.data ?? const <CampusEvent>[])
                .where((event) => event.isUpcoming)
                .toList(growable: false);
            return StreamBuilder<Set<String>>(
              stream: uid == null
                  ? Stream<Set<String>>.value(const <String>{})
                  : widget.service.watchJoinedEventIds(uid),
              builder: (context, joinedSnapshot) {
                final joined = joinedSnapshot.data ?? const <String>{};
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    Text(
                      'Upcoming on campus',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Discover events and let organizers know you are going.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    if (events.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: Text('No upcoming events yet.')),
                      )
                    else
                      for (final event in events) ...[
                        _EventCard(
                          event: event,
                          joined: joined.contains(event.id),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => EventDetailPage(
                                  event: event,
                                  service: widget.service,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.joined,
    required this.onTap,
  });

  final CampusEvent event;
  final bool joined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = event.dateTime;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EventBanner(event: event),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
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
                          event.category,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (joined) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const Text('Going', style: TextStyle(fontSize: 12)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    date == null
                        ? 'Date to be announced'
                        : '${date.day}/${date.month}/${date.year}'
                              '${event.startTime.isEmpty ? '' : ' • ${event.startTime}'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.location,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.people_outline,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${event.participantsCount} interested',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      BookmarkButton(
                        type: BookmarkType.event,
                        itemId: event.id,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventBanner extends StatelessWidget {
  const _EventBanner({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final url = event.imageUrl;
    if (CampusProfileService.isUsableImageUrl(url)) {
      return Image.network(
        url!,
        height: 150,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(context),
      );
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    final date = event.dateTime;
    return Container(
      height: 150,
      width: double.infinity,
      color: AppColors.primaryContainer,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_outlined,
              size: 44,
              color: AppColors.primary,
            ),
            if (date != null) ...[
              const SizedBox(height: 6),
              Text(
                '${date.day}/${date.month}/${date.year}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.event, this.service});

  final CampusEvent event;
  final EventService? service;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late final EventService _service = widget.service ?? EventService();
  bool _isToggling = false;

  Future<void> _toggleParticipation() async {
    final uid = _service.currentUserId;
    if (uid == null) {
      _showMessage('Sign in to join events.');
      return;
    }
    setState(() => _isToggling = true);
    try {
      await _service.toggleParticipation(widget.event.id);
      _showMessage('Participation updated.');
    } on Object catch (error) {
      _showMessage('Could not update participation. $error');
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  Future<void> _edit() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _EventComposerSheet(service: _service, event: widget.event),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.deleteEvent(widget.event.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage('Event deleted.');
    } on Object catch (error) {
      _showMessage('Could not delete event. $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final uid = _service.currentUserId;
    final date = event.dateTime;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event details'),
        actions: [
          if (event.isOwnedBy(uid))
            IconButton(
              tooltip: 'Edit event',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (event.isOwnedBy(uid))
            IconButton(
              tooltip: 'Delete event',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _EventBanner(event: event),
          const SizedBox(height: 16),
          Text(event.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          _DetailRow(
            icon: Icons.calendar_month_outlined,
            value: date == null ? 'Date to be announced' : _formatDate(date),
          ),
          const SizedBox(height: 8),
          _DetailRow(
            icon: Icons.schedule_outlined,
            value: event.startTime.isEmpty
                ? 'Time to be announced'
                : event.startTime,
          ),
          const SizedBox(height: 8),
          _DetailRow(icon: Icons.place_outlined, value: event.location),
          const SizedBox(height: 8),
          _DetailRow(
            icon: Icons.school_outlined,
            value: event.university.isEmpty
                ? 'Campus community'
                : event.university,
          ),
          const SizedBox(height: 16),
          Text(
            'About this event',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            event.description.isEmpty
                ? 'No description provided.'
                : event.description,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.people_outline, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(
                '${event.participantsCount} students interested',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (uid == null)
            SizedBox(
              width: double.maxFinite,
              child: OutlinedButton.icon(
                onPressed: _toggleParticipation,
                icon: const Icon(Icons.login_outlined),
                label: const Text('Sign in to join'),
              ),
            )
          else
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _service.watchParticipation(eventId: event.id, uid: uid),
              builder: (context, participationSnapshot) {
                final joined = participationSnapshot.data?.exists ?? false;
                return SizedBox(
                  width: double.maxFinite,
                  child: ElevatedButton.icon(
                    key: const Key('toggle_event_participation'),
                    onPressed: _isToggling ? null : _toggleParticipation,
                    icon: Icon(
                      joined ? Icons.check_circle : Icons.event_available,
                    ),
                    label: Text(
                      _isToggling
                          ? 'Updating...'
                          : (joined
                                ? 'Cancel participation'
                                : "I'm interested"),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(child: Text(value)),
      ],
    );
  }
}

class _AnnouncementsTab extends StatefulWidget {
  const _AnnouncementsTab({required this.service});

  final AnnouncementService service;

  @override
  State<_AnnouncementsTab> createState() => _AnnouncementsTabState();
}

class _AnnouncementsTabState extends State<_AnnouncementsTab> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Announcement>>(
      key: ValueKey<int>(_attempt),
      stream: widget.service.watchAnnouncements(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _ErrorState(
            message: 'Unable to load announcements.',
            onRetry: () => setState(() => _attempt++),
          );
        }

        final announcements = snapshot.data ?? const <Announcement>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Text(
              'Campus announcements',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            const Text(
              'Important updates shared by students.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (announcements.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: Text('No announcements yet.')),
              )
            else
              for (final announcement in announcements) ...[
                _AnnouncementCard(
                  announcement: announcement,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AnnouncementDetailPage(
                          announcement: announcement,
                          service: widget.service,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.announcement, required this.onTap});

  final Announcement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (announcement.isImportant)
              Container(
                width: double.infinity,
                color: AppColors.primaryContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: const Text(
                  'IMPORTANT',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          announcement.category,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          announcement.university,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    announcement.title,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    announcement.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnnouncementDetailPage extends StatefulWidget {
  const AnnouncementDetailPage({
    super.key,
    required this.announcement,
    this.service,
  });

  final Announcement announcement;
  final AnnouncementService? service;

  @override
  State<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends State<AnnouncementDetailPage> {
  late final AnnouncementService _service =
      widget.service ?? AnnouncementService();

  Future<void> _edit() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AnnouncementComposerSheet(
        service: _service,
        announcement: widget.announcement,
      ),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.deleteAnnouncement(widget.announcement.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage('Announcement deleted.');
    } on Object catch (error) {
      _showMessage('Could not delete announcement. $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    final isOwner = announcement.isOwnedBy(_service.currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcement'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Edit announcement',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (isOwner)
            IconButton(
              tooltip: 'Delete announcement',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (announcement.isImportant)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'IMPORTANT',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          if (announcement.isImportant) const SizedBox(height: 12),
          if (CampusProfileService.isUsableImageUrl(announcement.imageUrl))
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(
                announcement.imageUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          if (CampusProfileService.isUsableImageUrl(announcement.imageUrl))
            const SizedBox(height: 16),
          Text(
            announcement.title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            '${announcement.category} • ${announcement.university.isEmpty ? 'Campus community' : announcement.university}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(
            announcement.description.isEmpty
                ? 'No description provided.'
                : announcement.description,
          ),
          const SizedBox(height: 16),
          Text(
            'Posted by ${announcement.creatorName}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _EventComposerSheet extends StatefulWidget {
  const _EventComposerSheet({required this.service, this.event});

  final EventService service;
  final CampusEvent? event;

  @override
  State<_EventComposerSheet> createState() => _EventComposerSheetState();
}

class _EventComposerSheetState extends State<_EventComposerSheet> {
  static const List<String> _categories = [
    'Academic',
    'Social',
    'Sports',
    'Workshop',
    'Career',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController(
    text: widget.event?.title ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.event?.description ?? '');
  late final TextEditingController _dateController = TextEditingController(
    text: widget.event?.dateTime == null
        ? ''
        : '${widget.event!.dateTime!.year.toString().padLeft(4, '0')}-'
              '${widget.event!.dateTime!.month.toString().padLeft(2, '0')}-'
              '${widget.event!.dateTime!.day.toString().padLeft(2, '0')}',
  );
  late final TextEditingController _timeController = TextEditingController(
    text: widget.event?.startTime ?? '',
  );
  late final TextEditingController _locationController = TextEditingController(
    text: widget.event?.location ?? '',
  );
  late final TextEditingController _universityController =
      TextEditingController(text: widget.event?.university ?? '');

  late String _category;
  XFile? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.event?.category;
    _category = current != null && _categories.contains(current)
        ? current
        : _categories.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _locationController.dispose();
    _universityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (widget.event == null) {
        await widget.service.createEvent(
          title: _titleController.text,
          description: _descriptionController.text,
          date: _dateController.text,
          startTime: _timeController.text,
          location: _locationController.text,
          university: _universityController.text,
          category: _category,
          image: _image,
        );
      } else {
        await widget.service.updateEvent(
          eventId: widget.event!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          date: _dateController.text,
          startTime: _timeController.text,
          location: _locationController.text,
          university: _universityController.text,
          category: _category,
          image: _image,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.event == null ? 'Event created.' : 'Event updated.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save event. $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.event == null ? 'Create event' : 'Edit event',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('event_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Event title'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('event_description_field'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DatePickerFormField(
                      fieldKey: const Key('event_date_field'),
                      controller: _dateController,
                      labelText: 'Date',
                      hintText: 'Select date',
                      initialDate: widget.event?.dateTime,
                      validator: _requiredValidator,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('event_time_field'),
                      controller: _timeController,
                      decoration: const InputDecoration(
                        labelText: 'Start time',
                        hintText: '10:00 AM',
                      ),
                      validator: _requiredValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('event_location_field'),
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('event_category_field'),
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => _category = value ?? _category);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('event_university_field'),
                controller: _universityController,
                decoration: const InputDecoration(
                  labelText: 'University',
                  hintText: 'Uses your profile if empty',
                ),
              ),
              const SizedBox(height: 16),
              PhotoAttachmentPicker(onChanged: (file) => _image = file),
              if (_isSaving) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.maxFinite,
                child: ElevatedButton(
                  key: const Key('publish_event'),
                  onPressed: _isSaving ? null : _submit,
                  child: Text(
                    widget.event == null ? 'Create event' : 'Save changes',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }
}

class _AnnouncementComposerSheet extends StatefulWidget {
  const _AnnouncementComposerSheet({required this.service, this.announcement});

  final AnnouncementService service;
  final Announcement? announcement;

  @override
  State<_AnnouncementComposerSheet> createState() =>
      _AnnouncementComposerSheetState();
}

class _AnnouncementComposerSheetState
    extends State<_AnnouncementComposerSheet> {
  static const List<String> _categories = [
    'Academic',
    'Campus life',
    'Events',
    'Services',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController(
    text: widget.announcement?.title ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.announcement?.description ?? '');
  late final TextEditingController _universityController =
      TextEditingController(text: widget.announcement?.university ?? '');

  late String _category;
  late bool _isImportant;
  XFile? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.announcement?.category;
    _category = current != null && _categories.contains(current)
        ? current
        : _categories.first;
    _isImportant = widget.announcement?.isImportant ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _universityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (widget.announcement == null) {
        await widget.service.publishAnnouncement(
          title: _titleController.text,
          description: _descriptionController.text,
          university: _universityController.text,
          category: _category,
          isImportant: _isImportant,
          image: _image,
        );
      } else {
        await widget.service.updateAnnouncement(
          announcementId: widget.announcement!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          university: _universityController.text,
          category: _category,
          isImportant: _isImportant,
          image: _image,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.announcement == null
                ? 'Announcement published.'
                : 'Announcement updated.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save announcement. $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.announcement == null
                          ? 'New announcement'
                          : 'Edit announcement',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('announcement_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('announcement_description_field'),
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('announcement_category_field'),
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => _category = value ?? _category);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('announcement_university_field'),
                controller: _universityController,
                decoration: const InputDecoration(
                  labelText: 'University',
                  hintText: 'Uses your profile if empty',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('announcement_important_switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as important'),
                value: _isImportant,
                onChanged: (value) => setState(() => _isImportant = value),
              ),
              const SizedBox(height: 8),
              PhotoAttachmentPicker(onChanged: (file) => _image = file),
              if (_isSaving) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.maxFinite,
                child: ElevatedButton(
                  key: const Key('publish_announcement'),
                  onPressed: _isSaving ? null : _submit,
                  child: Text(
                    widget.announcement == null
                        ? 'Publish announcement'
                        : 'Save changes',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }
}
