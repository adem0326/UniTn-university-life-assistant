import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/bookmark_button.dart';
import '../../../bookmarks/data/bookmark_item.dart';
import '../../data/study_group.dart';
import '../../data/study_group_service.dart';

class StudyGroupsPage extends StatefulWidget {
  const StudyGroupsPage({super.key});

  @override
  State<StudyGroupsPage> createState() => _StudyGroupsPageState();
}

class _StudyGroupsPageState extends State<StudyGroupsPage> {
  final StudyGroupService _service = StudyGroupService();
  final TextEditingController _searchController = TextEditingController();

  String _filter = 'Discover';
  String _query = '';
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const Key('study_group_search_field'),
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search study groups...',
                  border: InputBorder.none,
                  isDense: true,
                ),
              )
            : const Text('Study Groups'),
        actions: [
          IconButton(
            tooltip: _searchOpen ? 'Close search' : 'Search',
            onPressed: _toggleSearch,
            icon: Icon(_searchOpen ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: _service.authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = authSnapshot.data;
          if (user == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 48, color: AppColors.primary),
                    SizedBox(height: 12),
                    Text(
                      'Sign in to discover and join study groups.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return StreamBuilder<Set<String>>(
            stream: _service.watchJoinedGroupIds(user.uid),
            builder: (context, joinedSnapshot) {
              if (joinedSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your memberships: ${joinedSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final joinedIds = joinedSnapshot.data ?? <String>{};

              return StreamBuilder<List<StudyGroup>>(
                stream: _service.watchGroups(),
                builder: (context, groupsSnapshot) {
                  if (groupsSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (groupsSnapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load study groups: ${groupsSnapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final groups = groupsSnapshot.data ?? <StudyGroup>[];
                  final visibleGroups = _visibleGroups(groups, joinedIds);

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'Discover',
                            label: Text('Discover'),
                          ),
                          ButtonSegment(
                            value: 'My Groups',
                            label: Text('My Groups'),
                          ),
                        ],
                        selected: {_filter},
                        onSelectionChanged: (value) {
                          setState(() => _filter = value.first);
                        },
                        showSelectedIcon: false,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _filter == 'Discover'
                            ? 'Groups for you'
                            : 'Your active groups',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      if (visibleGroups.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 40,
                              horizontal: 24,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: 44,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _filter == 'My Groups'
                                      ? 'You have not joined a group yet'
                                      : 'No study groups yet',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Create a group or join one to start studying together.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        for (final group in visibleGroups) ...[
                          _StudyGroupCard(
                            group: group,
                            joined: joinedIds.contains(group.id),
                            onOpen: () => _openGroup(group.id),
                            onMembershipChanged: (joined) =>
                                _changeMembership(group, joined),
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
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('create_study_group'),
        onPressed: _openCreateSheet,
        icon: const Icon(Icons.add),
        label: const Text('Create group'),
      ),
    );
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) _searchController.clear();
    });
  }

  List<StudyGroup> _visibleGroups(
    List<StudyGroup> groups,
    Set<String> joinedIds,
  ) {
    var result = List<StudyGroup>.from(groups);

    if (_filter == 'My Groups') {
      result = result.where((group) => joinedIds.contains(group.id)).toList();
    }

    if (_query.isEmpty) return result;

    return result.where((group) {
      final values = [
        group.name,
        group.course,
        group.description,
        group.university,
        group.fieldOfStudy,
        group.academicLevel,
        group.category,
        group.creatorName,
      ];
      return values.any(
        (value) => value.toLowerCase().contains(_query),
      );
    }).toList();
  }

  void _openGroup(String groupId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyGroupDetailPage(groupId: groupId),
      ),
    );
  }

  Future<void> _changeMembership(StudyGroup group, bool joined) async {
    final uid = _service.currentUserId;
    if (uid == null) {
      _showMessage(context, 'You must be signed in to do that.');
      return;
    }

    try {
      if (joined) {
        if (group.createdBy == uid) {
          _showMessage(context, 'The creator cannot leave this group.');
          return;
        }
        await _service.leaveGroup(group.id);
        if (!mounted) return;
        _showMessage(context, 'You left ${group.name}.');
      } else {
        await _service.joinGroup(group.id);
        if (!mounted) return;
        _showMessage(context, 'You joined ${group.name}.');
      }
    } on StudyGroupException catch (error) {
      if (!mounted) return;
      _showMessage(context, error.message, backgroundColor: AppColors.danger);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        context,
        'Could not update your membership.',
        backgroundColor: AppColors.danger,
      );
    }
  }

  Future<void> _openCreateSheet() async {
    if (_service.currentUserId == null) {
      _showMessage(context, 'Sign in to create a study group.');
      return;
    }

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CreateGroupSheet(service: _service),
    );

    if (created == true && mounted) {
      _showMessage(context, 'Study group created successfully.');
    }
  }
}

void _showMessage(
  BuildContext context,
  String message, {
  Color? backgroundColor,
}) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(message), backgroundColor: backgroundColor),
  );
}

class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar({this.imageUrl, this.radius = 48, this.iconSize = 24});

  final String? imageUrl;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return Icon(
        Icons.groups_outlined,
        color: AppColors.primary,
        size: iconSize,
      );
    }

    return Image.network(
      url,
      width: radius,
      height: radius,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Icon(
        Icons.groups_outlined,
        color: AppColors.primary,
        size: iconSize,
      ),
    );
  }
}

class _StudyGroupCard extends StatefulWidget {
  const _StudyGroupCard({
    required this.group,
    required this.joined,
    required this.onOpen,
    required this.onMembershipChanged,
  });

  final StudyGroup group;
  final bool joined;
  final VoidCallback onOpen;
  final Future<void> Function(bool joined) onMembershipChanged;

  @override
  State<_StudyGroupCard> createState() => _StudyGroupCardState();
}

class _StudyGroupCardState extends State<_StudyGroupCard> {
  bool _busy = false;

  Future<void> _handleMembership() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onMembershipChanged(widget.joined);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final cannotJoin = !widget.joined && group.isFull;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Center(
                      child: _GroupAvatar(
                        imageUrl: group.imageUrl,
                        iconSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: [
                            Text(
                              group.course,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              group.university.isEmpty
                                  ? '• Campus'
                                  : '• ${group.university}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(group.description),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text('${group.membersCount} members'),
                  const Spacer(),
                  BookmarkButton(
                    type: BookmarkType.studyGroup,
                    itemId: group.id,
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    key: Key('study_group_join_${group.id}'),
                    onPressed: _busy || cannotJoin ? null : _handleMembership,
                    style: TextButton.styleFrom(
                      foregroundColor: widget.joined
                          ? AppColors.textSecondary
                          : AppColors.primary,
                      backgroundColor: widget.joined
                          ? AppColors.surfaceSoft
                          : AppColors.primaryContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            widget.joined
                                ? 'Joined'
                                : cannotJoin
                                    ? 'Full'
                                    : 'Join',
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StudyGroupDetailPage extends StatefulWidget {
  const StudyGroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<StudyGroupDetailPage> createState() => _StudyGroupDetailPageState();
}

class _StudyGroupDetailPageState extends State<StudyGroupDetailPage> {
  final StudyGroupService _service = StudyGroupService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group details')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _service.watchGroup(widget.groupId),
        builder: (context, groupSnapshot) {
          if (groupSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (groupSnapshot.hasError || !groupSnapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load this group: ${groupSnapshot.error ?? 'Unknown error'}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!groupSnapshot.data!.exists) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This study group is no longer available.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final group = StudyGroup.fromFirestore(groupSnapshot.data!);
          final uid = _service.currentUserId;
          final membershipStream = uid == null
              ? Stream<DocumentSnapshot<Map<String, dynamic>>?>.value(null)
              : _service
                  .watchMembership(groupId: widget.groupId, uid: uid)
                  .map((snapshot) => snapshot);

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
            stream: membershipStream,
            builder: (context, membershipSnapshot) {
              final isMember =
                  membershipSnapshot.data?.exists ?? false;
              final membershipLabel = uid == null
                  ? 'Sign in to join this group.'
                  : group.createdBy == uid
                      ? 'You created this group'
                      : isMember
                          ? 'You are a member'
                          : 'You are not a member';

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Center(
                              child: _GroupAvatar(
                                imageUrl: group.imageUrl,
                                radius: 56,
                                iconSize: 30,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            group.name,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${group.course} • ${group.membersCount} members',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Created by ${group.creatorName}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            membershipLabel,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            group.description.isEmpty
                                ? 'No description provided.'
                                : group.description,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showMessage(
                              context,
                              'Group chat is not available in this module yet.',
                            ),
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text('Open group chat'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Upcoming sessions',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  StreamBuilder<List<StudySession>>(
                    stream: _service.watchSessions(widget.groupId),
                    builder: (context, sessionsSnapshot) {
                      if (sessionsSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (sessionsSnapshot.hasError) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Could not load sessions: ${sessionsSnapshot.error}',
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                        );
                      }

                      final sessions =
                          sessionsSnapshot.data ?? <StudySession>[];
                      if (sessions.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No sessions scheduled yet.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final session in sessions) ...[
                            _SessionTile(
                              day: _sessionDay(session.date, context),
                              date: _sessionDate(session.date),
                              title: session.title.isEmpty
                                  ? 'Study session'
                                  : session.title,
                              time: _sessionTime(session, context),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _sessionDay(Timestamp? timestamp, BuildContext context) {
    final date = timestamp?.toDate();
    if (date == null) return '—';
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return weekdays[date.weekday - 1];
  }

  String _sessionDate(Timestamp? timestamp) {
    final date = timestamp?.toDate();
    return date == null ? '—' : '${date.day}';
  }

  String _sessionTime(StudySession session, BuildContext context) {
    final date = session.date?.toDate();
    final time = date == null
        ? 'Time to be announced'
        : TimeOfDay.fromDateTime(date).format(context);
    return session.location.isEmpty ? time : '$time • ${session.location}';
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.day,
    required this.date,
    required this.title,
    required this.time,
  });

  final String day;
  final String date;
  final String title;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                day,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(date, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
        title: Text(title),
        subtitle: Text(time),
      ),
    );
  }
}

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet({required this.service});

  final StudyGroupService service;

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _courseController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  String _visibility = 'Public';
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      await widget.service.createGroup(
        name: _nameController.text,
        course: _courseController.text,
        description: _descriptionController.text,
        category: _visibility,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on StudyGroupException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not create the study group.',
          backgroundColor: AppColors.danger,
        );
      }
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Create study group',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('group_name_field'),
              controller: _nameController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Group name',
                hintText: 'Study group name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('group_course_field'),
              controller: _courseController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Course',
                hintText: 'Course code',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('group_description_field'),
              controller: _descriptionController,
              enabled: !_isSaving,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Public', label: Text('Public')),
                ButtonSegment(value: 'Private', label: Text('Private')),
              ],
              selected: {_visibility},
              onSelectionChanged: _isSaving
                  ? null
                  : (value) {
                      setState(() => _visibility = value.first);
                    },
              showSelectedIcon: false,
            ),
            if (_isSaving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('create_group_submit'),
              onPressed: _isSaving ? null : _submit,
              child: const Text('Create group'),
            ),
          ],
        ),
      ),
    );
  }
}
