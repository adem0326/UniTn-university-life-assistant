import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/campus_profile_service.dart';
import '../../../community/presentation/pages/community_feed_page.dart';
import '../../../events/data/event_service.dart';
import '../../../events/presentation/pages/events_page.dart';
import '../../../lost_and_found/data/lost_found_service.dart';
import '../../../lost_and_found/presentation/pages/lost_and_found_page.dart';
import '../../../marketplace/data/marketplace_service.dart';
import '../../../marketplace/presentation/pages/marketplace_page.dart';
import '../../../resources/data/resource_service.dart';
import '../../../resources/presentation/pages/resources_page.dart';
import '../../../study_groups/presentation/pages/study_groups_page.dart';
import '../../data/bookmark_filter.dart';
import '../../data/bookmark_item.dart';
import '../../data/bookmark_service.dart';

class BookmarksPage extends StatefulWidget {
  const BookmarksPage({super.key, this.service});

  final BookmarkService? service;

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  late final BookmarkService _service = widget.service ?? BookmarkService();
  final TextEditingController _searchController = TextEditingController();

  BookmarkType? _filter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _service.currentUserId;
    if (uid == null || uid.trim().isEmpty) {
      return Scaffold(
        key: const Key('bookmarks_page'),
        appBar: AppBar(title: const Text('Bookmarks')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sign in to view your saved items.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      key: const Key('bookmarks_page'),
      appBar: AppBar(title: const Text('Bookmarks')),
      body: StreamBuilder<List<BookmarkItem>>(
        stream: _service.watchItems(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load bookmarks: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final bookmarks = snapshot.data ?? const <BookmarkItem>[];
          final filtered = filterBookmarks(
            bookmarks
                .where((item) => _filter == null || item.type == _filter)
                .toList(growable: false),
            _searchQuery,
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  key: const Key('bookmarks_search_field'),
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search saved items...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: _searchController.clear,
                            icon: const Icon(Icons.close),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      ChoiceChip(
                        key: const Key('bookmark_filter_All'),
                        label: const Text('All'),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                        showCheckmark: false,
                      ),
                      for (final type in BookmarkType.values) ...[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: Key('bookmark_filter_${type.name}'),
                          label: Text(type.label),
                          selected: _filter == type,
                          onSelected: (_) => setState(() => _filter = type),
                          showCheckmark: false,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: bookmarks.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No saved items yet. Use the bookmark button on posts, products, events, resources, groups, and lost & found items.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : filtered.isEmpty
                    ? const Center(
                        child: Text('No bookmarks match your search'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) => _BookmarkCard(
                          item: filtered[index],
                          onOpen: () => _openItem(filtered[index]),
                          onRemove: () => _removeItem(filtered[index]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openItem(BookmarkItem item) async {
    if (!item.available) {
      _showMessage('This item is no longer available.');
      return;
    }

    switch (item.type) {
      case BookmarkType.post:
        _push(const CommunityFeedPage());
      case BookmarkType.marketplace:
        final product = await MarketplaceService().getProduct(item.id);
        if (!mounted) return;
        if (product == null) {
          _showMessage('This item is no longer available.');
          return;
        }
        _push(MarketplaceDetailPage(item: product));
      case BookmarkType.event:
        final event = await EventService().getEvent(item.id);
        if (!mounted) return;
        if (event == null) {
          _showMessage('This event is no longer available.');
          return;
        }
        _push(EventDetailPage(event: event));
      case BookmarkType.resource:
        final resource = await ResourceService().getResource(item.id);
        if (!mounted) return;
        if (resource == null) {
          _showMessage('This resource is no longer available.');
          return;
        }
        _push(ResourcesPage());
      case BookmarkType.studyGroup:
        _push(StudyGroupDetailPage(groupId: item.id));
      case BookmarkType.lostFound:
        final lostItem = await LostFoundService().getItem(item.id);
        if (!mounted) return;
        if (lostItem == null) {
          _showMessage('This item is no longer available.');
          return;
        }
        _push(LostFoundDetailPage(item: lostItem));
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _removeItem(BookmarkItem item) async {
    try {
      await _service.remove(item.type, item.id);
    } on Object catch (error) {
      _showMessage('Could not remove bookmark. $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({
    required this.item,
    required this.onOpen,
    required this.onRemove,
  });

  final BookmarkItem item;
  final VoidCallback onOpen;
  final Future<void> Function() onRemove;

  @override
  Widget build(BuildContext context) {
    final imageUrl = CampusProfileService.isUsableImageUrl(item.imageUrl)
        ? item.imageUrl
        : null;

    return Card(
      child: ListTile(
        key: Key('bookmark_item_${item.type.name}_${item.id}'),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primaryContainer,
          backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl),
          child: imageUrl == null
              ? Icon(item.type.icon, color: AppColors.primary)
              : null,
        ),
        title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              item.type.label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: IconButton(
          key: Key('bookmark_remove_${item.type.name}_${item.id}'),
          tooltip: 'Remove bookmark',
          onPressed: onRemove,
          icon: const Icon(Icons.bookmark, color: AppColors.primary),
        ),
        onTap: onOpen,
      ),
    );
  }
}
