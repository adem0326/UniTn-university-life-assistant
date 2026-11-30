import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/notification_bell_button.dart';
import '../../../../shared/widgets/photo_attachment_picker.dart';
import '../../data/community_post.dart';
import '../../data/community_service.dart';

class CommunityFeedPage extends StatefulWidget {
  const CommunityFeedPage({super.key, this.service});

  final CommunityService? service;

  @override
  State<CommunityFeedPage> createState() => _CommunityFeedPageState();
}

class _CommunityFeedPageState extends State<CommunityFeedPage> {
  late final CommunityService _service = widget.service ?? CommunityService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _composerOpen = false;
  String _composerType = 'Discussion';
  String _searchQuery = '';
  String _universityFilter = 'All Universities';
  String _feedFilter = 'Trending';

  static const List<String> _feedFilters = [
    'Trending',
    'My University',
    'Study Groups',
    'Discussions',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CommunityViewer?>(
      stream: _service.watchViewer(),
      builder: (context, viewerSnapshot) {
        if (viewerSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (viewerSnapshot.hasError) {
          return Scaffold(
            appBar: _buildAppBar(context),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load your session: ${viewerSnapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final viewer = viewerSnapshot.data;
        if (viewer == null) {
          return Scaffold(
            appBar: _buildAppBar(context),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 48,
                      color: AppColors.primary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Sign in to view and post in the community.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: _buildAppBar(context, uid: viewer.uid),
          floatingActionButton: FloatingActionButton(
            key: const Key('community_create_post'),
            tooltip: 'Create post',
            onPressed: () => _openComposer(),
            child: const Icon(Icons.add),
          ),
          body: StreamBuilder<CommunityProfile>(
            stream: _service.watchProfile(viewer.uid),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your profile: ${profileSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final myProfile =
                  profileSnapshot.data ??
                  CommunityProfile(
                    uid: viewer.uid,
                    name: viewer.email ?? 'Student',
                    email: viewer.email,
                  );

              return StreamBuilder<Set<String>>(
                stream: _service.watchBookmarkedIds(viewer.uid),
                builder: (context, bookmarkSnapshot) {
                  if (bookmarkSnapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load bookmarks: ${bookmarkSnapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final bookmarkedPostIds =
                      bookmarkSnapshot.data ?? const <String>{};

                  return Column(
                    children: [
                      _buildSearchField(),
                      Expanded(
                        child: StreamBuilder<List<CommunityPost>>(
                          stream: _service.watchPosts(),
                          builder: (context, postsSnapshot) {
                            if (postsSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (postsSnapshot.hasError) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    'Could not load community posts: ${postsSnapshot.error}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              );
                            }

                            final posts =
                                postsSnapshot.data ?? <CommunityPost>[];
                            final universities = _universitiesFrom(
                              posts,
                              myProfile,
                            );
                            final visiblePosts = _filterPosts(posts, myProfile);

                            return ListView(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                              children: [
                                _buildUniversityChips(universities),
                                const SizedBox(height: 12),
                                _buildComposerCard(),
                                const SizedBox(height: 12),
                                _buildFeedFilterChips(),
                                const SizedBox(height: 12),
                                if (visiblePosts.isEmpty)
                                  _buildEmptyState()
                                else
                                  for (final post in visiblePosts)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: _CommunityPostCard(
                                        post: post,
                                        service: _service,
                                        currentUserId: viewer.uid,
                                        bookmarked: bookmarkedPostIds.contains(
                                          post.postId,
                                        ),
                                        onComments: () => _openComments(post),
                                      ),
                                    ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, {String? uid}) {
    final canPop = Navigator.canPop(context);
    return AppBar(
      leading: canPop
          ? IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SmartCampus',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text('Community', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        NotificationBellButton(
          uid: uid,
          buttonKey: const Key('community_notifications_button'),
          onPressed: () {
            Navigator.of(context).pushNamed('/notifications');
          },
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        key: const Key('community_search_field'),
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search community posts...',
          prefixIcon: const Icon(Icons.search, color: AppColors.primary),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _searchController.clear,
                  icon: const Icon(Icons.close),
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildUniversityChips(List<String> universities) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: 'All Universities',
            icon: Icons.public,
            selected: _universityFilter == 'All Universities',
            onTap: () => setState(() => _universityFilter = 'All Universities'),
          ),
          for (final university in universities) ...[
            const SizedBox(width: 8),
            _FilterChip(
              label: university,
              selected: _universityFilter == university,
              onTap: () => setState(() => _universityFilter = university),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComposerCard() {
    if (_composerOpen) {
      return CommunityPostComposer(
        key: const Key('community_composer'),
        service: _service,
        initialType: _composerType,
        onCancel: _closeComposer,
        onPublished: () {
          _closeComposer();
          _showMessage(context, 'Post published successfully.');
        },
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openComposer(),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primaryContainer,
                      child: Icon(Icons.person, color: AppColors.primary),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Share something with peers...',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Icon(Icons.edit_outlined, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: _ComposerAction(
                    icon: Icons.image_outlined,
                    label: 'Photo',
                    onTap: () => _openComposer(type: 'Discussion'),
                  ),
                ),
                Expanded(
                  child: _ComposerAction(
                    icon: Icons.groups_outlined,
                    label: 'Study Group',
                    onTap: () => _openComposer(type: 'Study Group'),
                  ),
                ),
                Expanded(
                  child: _ComposerAction(
                    icon: Icons.forum_outlined,
                    label: 'Discussion',
                    onTap: () => _openComposer(type: 'Discussion'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final label in _feedFilters) ...[
            ChoiceChip(
              label: Text(label),
              selected: _feedFilter == label,
              onSelected: (_) => setState(() => _feedFilter = label),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          children: [
            Icon(
              Icons.forum_outlined,
              size: 44,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'No posts yet',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Be the first to share something with your campus community.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _universitiesFrom(
    List<CommunityPost> posts,
    CommunityProfile myProfile,
  ) {
    final values = <String>[
      if (myProfile.hasUniversity) myProfile.university,
      for (final post in posts) ...[
        if (post.university.isNotEmpty) post.university,
      ],
    ];

    final seen = <String>{};
    final universities = <String>[];
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) universities.add(trimmed);
    }
    universities.sort();
    return universities;
  }

  List<CommunityPost> _filterPosts(
    List<CommunityPost> posts,
    CommunityProfile myProfile,
  ) {
    var result = List<CommunityPost>.from(posts);

    if (_searchQuery.isNotEmpty) {
      result = result
          .where((post) => post.content.toLowerCase().contains(_searchQuery))
          .toList();
    }

    if (_universityFilter != 'All Universities') {
      result = result
          .where(
            (post) =>
                post.university.toLowerCase() ==
                _universityFilter.toLowerCase(),
          )
          .toList();
    }

    switch (_feedFilter) {
      case 'My University':
        if (!myProfile.hasUniversity) return <CommunityPost>[];
        result = result
            .where(
              (post) =>
                  post.university.toLowerCase() ==
                  myProfile.university.toLowerCase(),
            )
            .toList();
      case 'Study Groups':
        result = result
            .where((post) => post.type.toLowerCase() == 'study group')
            .toList();
      case 'Discussions':
        result = result
            .where((post) => post.type.toLowerCase() == 'discussion')
            .toList();
    }

    return result;
  }

  void _openComposer({String type = 'Discussion'}) {
    setState(() {
      _composerType = type;
      _composerOpen = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _closeComposer() {
    if (!mounted) return;
    setState(() => _composerOpen = false);
  }

  Future<void> _openComments(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SizedBox(
            height: math.min(560, MediaQuery.of(context).size.height * 0.82),
            child: _CommentsSheet(service: _service, post: post),
          ),
        );
      },
    );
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

String _formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'Just now';

  final difference = DateTime.now().difference(timestamp.toDate());
  if (difference.inSeconds < 60) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';

  final date = timestamp.toDate();
  return '${date.day}/${date.month}/${date.year}';
}

List<String> _hashtagsFrom(String content) {
  final matches = RegExp(r'#\w+').allMatches(content);
  return matches.map((match) => match.group(0)!).toList();
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({this.photoUrl, this.radius = 20});

  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    if (url == null || url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primaryContainer,
        child: Icon(Icons.person, color: AppColors.primary, size: radius),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryContainer,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              Icon(Icons.person, color: AppColors.primary, size: radius),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: AppColors.outline),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon!,
                size: 18,
                color: selected ? AppColors.surface : AppColors.primary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.surface : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerAction extends StatelessWidget {
  const _ComposerAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    );
  }
}

class _CommunityPostCard extends StatefulWidget {
  const _CommunityPostCard({
    required this.post,
    required this.service,
    required this.currentUserId,
    required this.bookmarked,
    required this.onComments,
  });

  final CommunityPost post;
  final CommunityService service;
  final String currentUserId;
  final bool bookmarked;
  final VoidCallback onComments;

  @override
  State<_CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<_CommunityPostCard> {
  bool _likeBusy = false;
  bool _bookmarkBusy = false;
  bool _deleteBusy = false;

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    setState(() => _likeBusy = true);
    try {
      await widget.service.toggleLike(widget.post.postId);
    } on CommunityException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not update the like.',
          backgroundColor: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  Future<void> _toggleBookmark() async {
    if (_bookmarkBusy) return;
    setState(() => _bookmarkBusy = true);
    try {
      await widget.service.toggleBookmark(widget.post.postId);
    } on CommunityException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not update the bookmark.',
          backgroundColor: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _bookmarkBusy = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text(
          'This post and its comments and likes will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleteBusy = true);
    try {
      await widget.service.deletePost(widget.post);
    } on CommunityException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not delete the post.',
          backgroundColor: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _deleteBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final tags = _hashtagsFrom(post.content);
    final metadata = [
      if (post.fieldOfStudy.isNotEmpty) post.fieldOfStudy,
      if (post.academicLevel.isNotEmpty) post.academicLevel,
      _formatTimestamp(post.createdAt),
    ].join(' • ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AuthorAvatar(photoUrl: post.authorPhotoUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.authorName.isEmpty
                                  ? 'Student'
                                  : post.authorName,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          if (post.university.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  post.university,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        metadata,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _buildOptionsButton(),
              ],
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tags
                    .map(
                      (tag) => Chip(
                        label: Text(tag),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 10),
            Text(post.content, key: const Key('published_post_content')),
            if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  post.imageUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 180,
                      color: AppColors.surfaceSoft,
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    height: 180,
                    color: AppColors.surfaceSoft,
                    child: const Center(
                      child: Text('Image could not be loaded.'),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            StreamBuilder<bool>(
              stream: widget.service.watchPostLike(
                postId: post.postId,
                uid: widget.currentUserId,
              ),
              builder: (context, likeSnapshot) {
                final liked = likeSnapshot.data ?? false;
                return Row(
                  children: [
                    IconButton(
                      tooltip: liked ? 'Unlike post' : 'Like post',
                      onPressed: _likeBusy ? null : _toggleLike,
                      icon: Icon(
                        liked ? Icons.favorite : Icons.favorite_border,
                        color: liked ? AppColors.danger : null,
                      ),
                    ),
                    Text('${post.likesCount}'),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Comments',
                      onPressed: widget.onComments,
                      icon: const Icon(Icons.chat_bubble_outline),
                    ),
                    Text('${post.commentsCount}'),
                    const Spacer(),
                    IconButton(
                      tooltip: widget.bookmarked
                          ? 'Remove bookmark'
                          : 'Bookmark post',
                      onPressed: _bookmarkBusy ? null : _toggleBookmark,
                      icon: Icon(
                        widget.bookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: widget.bookmarked ? AppColors.primary : null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsButton() {
    if (widget.post.authorId != widget.currentUserId || _deleteBusy) {
      return const SizedBox(width: 48);
    }

    return PopupMenuButton<String>(
      tooltip: 'Post options',
      onSelected: (value) {
        if (value == 'delete') _confirmDelete();
      },
      itemBuilder: (context) => const [
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: AppColors.danger),
              SizedBox(width: 8),
              Text('Delete post'),
            ],
          ),
        ),
      ],
      icon: const Icon(Icons.more_horiz),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.service, required this.post});

  final CommunityService service;
  final CommunityPost post;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSending) return;
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await widget.service.addComment(
        postId: widget.post.postId,
        content: content,
      );
      if (!mounted) return;
      _controller.clear();
    } on CommunityException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not post your comment.',
          backgroundColor: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Comments',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<List<CommunityComment>>(
            stream: widget.service.watchPostComments(widget.post.postId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load comments: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final comments = snapshot.data ?? <CommunityComment>[];
              if (comments.isEmpty) {
                return const Center(
                  child: Text(
                    'No comments yet. Start the conversation.',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: comments.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return _CommentTile(comment: comments[index]);
                },
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('community_comment_field'),
                  controller: _controller,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Write a comment...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('send_community_comment'),
                tooltip: 'Send comment',
                onPressed: _controller.text.trim().isEmpty || _isSending
                    ? null
                    : _submit,
                icon: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final CommunityComment comment;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AuthorAvatar(photoUrl: comment.authorPhotoUrl, radius: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      comment.authorName.isEmpty
                          ? 'Student'
                          : comment.authorName,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTimestamp(comment.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(comment.content),
            ],
          ),
        ),
      ],
    );
  }
}

class CommunityPostComposer extends StatefulWidget {
  const CommunityPostComposer({
    super.key,
    required this.service,
    required this.initialType,
    required this.onCancel,
    required this.onPublished,
  });

  final CommunityService service;
  final String initialType;
  final VoidCallback onCancel;
  final VoidCallback onPublished;

  @override
  State<CommunityPostComposer> createState() => _CommunityPostComposerState();
}

class _CommunityPostComposerState extends State<CommunityPostComposer> {
  static const List<String> _postTypes = [
    'Discussion',
    'Study Group',
    'Resource',
  ];

  final TextEditingController _controller = TextEditingController();
  late String _type;
  XFile? _image;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _type = _postTypes.contains(widget.initialType)
        ? widget.initialType
        : 'Discussion';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_isSubmitting) return;
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.service.createPost(
        content: content,
        type: _type,
        image: _image,
      );
      if (!mounted) return;
      widget.onPublished();
    } on CommunityException catch (error) {
      if (mounted) {
        _showMessage(context, error.message, backgroundColor: AppColors.danger);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Could not publish your post.',
          backgroundColor: AppColors.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPublish = _controller.text.trim().isNotEmpty && !_isSubmitting;
    final composerWidth = math.max(
      0.0,
      math.min(MediaQuery.sizeOf(context).width - 32, 600.0),
    );

    return Center(
      child: SizedBox(
        width: composerWidth,
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Create post',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: widget.onCancel,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('post_text_field'),
                controller: _controller,
                maxLines: 5,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Share an update, resource, or question...',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('post_type_selector'),
                initialValue: _type,
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) setState(() => _type = value);
                      },
                items: _postTypes
                    .map(
                      (type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      ),
                    )
                    .toList(),
                decoration: const InputDecoration(
                  labelText: 'Post type',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              PhotoAttachmentPicker(onChanged: (file) => _image = file),
              if (_isSubmitting) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting ? null : widget.onCancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('publish_community_post'),
                      onPressed: canPublish ? _publish : null,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      child: const Text('Publish'),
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
