import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/campus_profile_service.dart';
import '../../../../core/services/contact_launcher.dart';
import '../../../../shared/widgets/bookmark_button.dart';
import '../../../../shared/widgets/date_picker_field.dart';
import '../../../../shared/widgets/photo_attachment_picker.dart';
import '../../../bookmarks/data/bookmark_item.dart';
import '../../data/lost_found_item.dart';
import '../../data/lost_found_service.dart';

class LostAndFoundPage extends StatefulWidget {
  const LostAndFoundPage({super.key, this.service});

  final LostFoundService? service;

  @override
  State<LostAndFoundPage> createState() => _LostAndFoundPageState();
}

class _LostAndFoundPageState extends State<LostAndFoundPage> {
  late final LostFoundService _service = widget.service ?? LostFoundService();
  final TextEditingController _searchController = TextEditingController();

  String _filter = 'All';
  bool _searchOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CampusItem> _visibleItems(List<CampusItem> items) {
    final query = _searchController.text.trim().toLowerCase();
    return items
        .where((item) {
          final matchesType =
              _filter == 'All' ||
              (_filter == 'Lost' && item.type == CampusItemType.lost) ||
              (_filter == 'Found' && item.type == CampusItemType.found);
          final matchesQuery =
              query.isEmpty ||
              item.title.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query);
          return matchesType && matchesQuery;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const Key('lost_found_search_field'),
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search items...',
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              )
            : const Text('Lost & Found'),
        actions: [
          IconButton(
            tooltip: _searchOpen ? 'Close search' : 'Search items',
            onPressed: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) _searchController.clear();
              });
            },
            icon: Icon(_searchOpen ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: StreamBuilder<List<CampusItem>>(
        stream: _service.watchItems(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 40,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load Lost & Found announcements.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(() {}),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = _visibleItems(snapshot.data ?? const <CampusItem>[]);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Help campus items find their way home.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'All', label: Text('All')),
                  ButtonSegment(value: 'Lost', label: Text('Lost')),
                  ButtonSegment(value: 'Found', label: Text('Found')),
                ],
                selected: {_filter},
                onSelectionChanged: (value) {
                  setState(() => _filter = value.first);
                },
                showSelectedIcon: false,
              ),
              const SizedBox(height: 16),
              Text(
                '${items.length} ${items.length == 1 ? 'item' : 'items'} nearby',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 10),
              for (final item in items) ...[
                _CampusItemCard(
                  item: item,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LostFoundDetailPage(item: item, service: _service),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: Text('No items in this category yet.')),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('report_lost_found_item'),
        onPressed: _openReportSheet,
        icon: const Icon(Icons.add),
        label: const Text('Report item'),
      ),
    );
  }

  Future<void> _openReportSheet() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReportItemSheet(service: _service),
    );
  }
}

class _ItemImage extends StatelessWidget {
  const _ItemImage({required this.item});

  final CampusItem item;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl;
    if (CampusProfileService.isUsableImageUrl(url)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          url!,
          height: 220,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(context, 220, 96),
        ),
      );
    }
    return _placeholder(context, 220, 96);
  }

  Widget _placeholder(BuildContext context, double height, double iconSize) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(item.icon, size: iconSize, color: AppColors.primary),
    );
  }
}

class _CampusItemCard extends StatelessWidget {
  const _CampusItemCard({required this.item, required this.onTap});

  final CampusItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = item.isLost ? AppColors.danger : AppColors.cyan;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: AppColors.primary, size: 32),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Text(
                          item.category,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            item.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.time,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              BookmarkButton(type: BookmarkType.lostFound, itemId: item.id),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class LostFoundDetailPage extends StatefulWidget {
  const LostFoundDetailPage({super.key, required this.item, this.service});

  final CampusItem item;
  final LostFoundService? service;

  @override
  State<LostFoundDetailPage> createState() => _LostFoundDetailPageState();
}

class _LostFoundDetailPageState extends State<LostFoundDetailPage> {
  late final LostFoundService _service = widget.service ?? LostFoundService();

  Future<void> _contactOwner() async {
    try {
      await ContactLauncher.open(widget.item.contactInfo);
    } on Object catch (error) {
      _showMessage('$error');
    }
  }

  Future<void> _openMap() async {
    try {
      await ContactLauncher.openMap(widget.item.location);
    } on Object catch (error) {
      _showMessage('$error');
    }
  }

  Future<void> _toggleResolved() async {
    try {
      await _service.setResolved(widget.item.id, !widget.item.isResolved);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage(
        widget.item.isResolved ? 'Report reopened.' : 'Report marked resolved.',
      );
    } on Object catch (error) {
      _showMessage('Could not update report. $error');
    }
  }

  Future<void> _edit() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReportItemSheet(service: _service, item: widget.item),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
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
      await _service.deleteItem(widget.item.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage('Report deleted.');
    } on Object catch (error) {
      _showMessage('Could not delete report. $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isOwner = item.isOwnedBy(_service.currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Item details'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Edit report',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (isOwner)
            IconButton(
              tooltip: 'Delete report',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ItemImage(item: item),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (item.isLost ? AppColors.danger : AppColors.cyan)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.statusLabel,
                  style: TextStyle(
                    color: item.isLost ? AppColors.danger : AppColors.cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(item.category),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          _DetailInfoRow(
            icon: Icons.location_on_outlined,
            value: item.location,
          ),
          const SizedBox(height: 8),
          _DetailInfoRow(icon: Icons.access_time, value: item.time),
          const SizedBox(height: 16),
          Text('Description', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            item.description.isEmpty
                ? 'No description provided.'
                : item.description,
          ),
          const SizedBox(height: 8),
          Text(
            'Contact: ${item.contactInfo.isEmpty ? 'Not provided' : item.contactInfo}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryContainer,
              backgroundImage:
                  CampusProfileService.isUsableImageUrl(item.ownerPhotoUrl)
                  ? NetworkImage(item.ownerPhotoUrl!)
                  : null,
              child: CampusProfileService.isUsableImageUrl(item.ownerPhotoUrl)
                  ? null
                  : const Icon(Icons.person, color: AppColors.primary),
            ),
            title: Text(item.ownerName),
            subtitle: const Text('Student • Community member'),
            trailing: const Icon(
              Icons.verified_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('contact_item_reporter'),
            onPressed: _contactOwner,
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(item.isLost ? 'I found this item' : 'Contact finder'),
          ),
          if (item.isLost) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _openMap,
              icon: const Icon(Icons.place_outlined),
              label: const Text('View location'),
            ),
          ],
          if (isOwner) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _toggleResolved,
              icon: Icon(
                item.isResolved
                    ? Icons.restore_outlined
                    : Icons.check_circle_outline,
              ),
              label: Text(
                item.isResolved ? 'Reopen report' : 'Mark as resolved',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({required this.icon, required this.value});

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

class _ReportItemSheet extends StatefulWidget {
  const _ReportItemSheet({required this.service, this.item});

  final LostFoundService service;
  final CampusItem? item;

  @override
  State<_ReportItemSheet> createState() => _ReportItemSheetState();
}

class _ReportItemSheetState extends State<_ReportItemSheet> {
  static const List<String> _categories = [
    'Personal items',
    'Cards & IDs',
    'Electronics',
    'Books & notes',
    'Clothing',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController(
    text: widget.item?.title ?? '',
  );
  late final TextEditingController _locationController = TextEditingController(
    text: widget.item?.location ?? '',
  );
  late final TextEditingController _dateController = TextEditingController(
    text: widget.item?.itemDateLabel ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.item?.description ?? '');
  late final TextEditingController _contactController = TextEditingController(
    text: widget.item?.contactInfo ?? '',
  );

  late CampusItemType _type;
  late String _category;
  XFile? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.item?.type ?? CampusItemType.lost;
    final current = widget.item?.category;
    _category = current != null && _categories.contains(current)
        ? current
        : _categories.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (widget.item == null) {
        await widget.service.publishItem(
          title: _titleController.text,
          description: _descriptionController.text,
          type: _type,
          category: _category,
          location: _locationController.text,
          contactInfo: _contactController.text,
          itemDateLabel: _dateController.text,
          image: _image,
        );
      } else {
        await widget.service.updateItem(
          itemId: widget.item!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          type: _type,
          category: _category,
          location: _locationController.text,
          contactInfo: _contactController.text,
          itemDateLabel: _dateController.text,
          image: _image,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.item == null ? 'Report published.' : 'Report updated.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save report. $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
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
                      widget.item == null ? 'Report an item' : 'Edit report',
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
              SegmentedButton<CampusItemType>(
                segments: const [
                  ButtonSegment(
                    value: CampusItemType.lost,
                    label: Text('I lost something'),
                  ),
                  ButtonSegment(
                    value: CampusItemType.found,
                    label: Text('I found something'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (value) {
                  setState(() => _type = value.first);
                },
                showSelectedIcon: false,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('lost_found_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Item name'),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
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
                key: const Key('lost_found_location_field'),
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Campus location',
                  hintText: 'Building, room, or nearby landmark',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              DatePickerFormField(
                fieldKey: const Key('lost_found_date_field'),
                controller: _dateController,
                labelText: 'Date (optional)',
                hintText: 'Select date and time',
                initialDate: widget.item?.itemDate?.toDate(),
                includeTime: true,
                clearable: true,
                clearButtonKey: const Key('lost_found_date_clear'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('lost_found_description_field'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Add details that help identify the item',
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('lost_found_contact_field'),
                controller: _contactController,
                decoration: const InputDecoration(
                  labelText: 'Contact information',
                  hintText: 'Email, phone number, or link',
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              PhotoAttachmentPicker(onChanged: (file) => _image = file),
              if (_isSaving) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.maxFinite,
                child: ElevatedButton(
                  key: const Key('submit_lost_found_report'),
                  onPressed: _isSaving ? null : _submit,
                  child: Text(
                    widget.item == null
                        ? 'Publish ${_type.name.toLowerCase()} report'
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
