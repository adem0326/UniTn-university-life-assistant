import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/campus_profile_service.dart';
import '../../../../core/services/contact_launcher.dart';
import '../../../../shared/widgets/photo_attachment_picker.dart';
import '../../data/marketplace_product.dart';
import '../../data/marketplace_service.dart';

class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key, this.service});

  final MarketplaceService? service;

  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  late final MarketplaceService _service = widget.service ?? MarketplaceService();
  final Set<String> _saved = <String>{};
  final TextEditingController _searchController = TextEditingController();

  String _category = 'All';
  bool _searchOpen = false;

  static const List<String> _categories = [
    'All',
    'Textbooks',
    'Electronics',
    'Furniture',
    'Services',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MarketplaceProduct> _visibleProducts(List<MarketplaceProduct> products) {
    final query = _searchController.text.trim().toLowerCase();
    return products.where((product) {
      final matchesCategory =
          _category == 'All' || product.category == _category;
      final matchesQuery = query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const Key('marketplace_search_field'),
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search products...',
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              )
            : const Text('Marketplace'),
        actions: [
          IconButton(
            tooltip: _searchOpen ? 'Close search' : 'Search',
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
      body: StreamBuilder<User?>(
        stream: _service.authStateChanges,
        builder: (context, authSnapshot) {
          final uid = authSnapshot.data?.uid;
          return StreamBuilder<List<MarketplaceProduct>>(
            stream: _service.watchProducts(),
            builder: (context, productSnapshot) {
              if (productSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (productSnapshot.hasError) {
                return _ErrorState(
                  message: 'Unable to load marketplace products.',
                  onRetry: () => setState(() {}),
                );
              }

              final products =
                  _visibleProducts(productSnapshot.data ?? const <MarketplaceProduct>[]);
              return StreamBuilder<Set<String>>(
                stream: uid == null
                    ? Stream<Set<String>>.value(const <String>{})
                    : _service.watchBookmarks(uid),
                builder: (context, bookmarkSnapshot) {
                  final bookmarks = bookmarkSnapshot.data ?? _saved;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      Text(
                        'Student essentials',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Buy and sell with students across campuses',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final category in _categories) ...[
                              ChoiceChip(
                                label: Text(category),
                                selected: _category == category,
                                onSelected: (_) {
                                  setState(() => _category = category);
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (products.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text('No products listed in this category yet.'),
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final item = products[index];
                            return _MarketplaceCard(
                              item: item,
                              saved: bookmarks.contains(item.id),
                              onSave: () => _toggleSave(item, uid),
                              onOpen: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => MarketplaceDetailPage(
                                      item: item,
                                      service: _service,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('publish_marketplace_item'),
        onPressed: _openPublishSheet,
        icon: const Icon(Icons.add),
        label: const Text('Sell item'),
      ),
    );
  }

  Future<void> _toggleSave(MarketplaceProduct item, String? uid) async {
    if (uid == null) {
      _showMessage('Sign in to save products.');
      return;
    }
    try {
      await _service.toggleBookmark(item.id);
    } on Object catch (error) {
      _showMessage('Could not update saved items. $error');
    }
  }

  Future<void> _openPublishSheet() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PublishItemSheet(service: _service),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.product, this.height = 220, this.iconSize = 96});

  final MarketplaceProduct product;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    for (final url in product.imageUrls) {
      if (!CampusProfileService.isUsableImageUrl(url)) continue;
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          url,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(context),
        ),
      );
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(product.icon, size: iconSize, color: AppColors.primary),
    );
  }
}

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard({
    required this.item,
    required this.saved,
    required this.onSave,
    required this.onOpen,
  });

  final MarketplaceProduct item;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  _ProductImage(
                    product: item,
                    height: double.infinity,
                    iconSize: 52,
                  ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: IconButton(
                      tooltip: saved ? 'Remove saved item' : 'Save item',
                      onPressed: onSave,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                      ),
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                        color: saved ? AppColors.primary : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.priceLabel,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.location,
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

class MarketplaceDetailPage extends StatefulWidget {
  const MarketplaceDetailPage({
    super.key,
    required this.item,
    this.service,
  });

  final MarketplaceProduct item;
  final MarketplaceService? service;

  @override
  State<MarketplaceDetailPage> createState() => _MarketplaceDetailPageState();
}

class _MarketplaceDetailPageState extends State<MarketplaceDetailPage> {
  late final MarketplaceService _service =
      widget.service ?? MarketplaceService();

  Future<void> _contactSeller() async {
    try {
      await ContactLauncher.open(widget.item.sellerContact);
    } on Object catch (error) {
      _showMessage('$error');
    }
  }

  Future<void> _edit() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PublishItemSheet(
        service: _service,
        product: widget.item,
      ),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete product?'),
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
      await _service.deleteProduct(widget.item.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage('Product deleted.');
    } on Object catch (error) {
      _showMessage('Could not delete product. $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
              tooltip: 'Edit product',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (isOwner)
            IconButton(
              tooltip: 'Delete product',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ProductImage(product: item),
          const SizedBox(height: 16),
          Text(item.title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            item.priceLabel,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryContainer,
                  backgroundImage: CampusProfileService.isUsableImageUrl(
                          item.sellerPhotoUrl)
                      ? NetworkImage(item.sellerPhotoUrl!)
                      : null,
                  child: CampusProfileService.isUsableImageUrl(item.sellerPhotoUrl)
                      ? null
                      : const Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.sellerName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Verified student • ${item.location}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.verified, color: AppColors.primary),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Description', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(item.description.isEmpty ? 'No description provided.' : item.description),
          const SizedBox(height: 8),
          Text(
            'Contact: ${item.sellerContact.isEmpty ? 'Not provided' : item.sellerContact}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            key: const Key('contact_marketplace_seller'),
            onPressed: _contactSeller,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Contact seller'),
          ),
        ],
      ),
    );
  }
}

class _PublishItemSheet extends StatefulWidget {
  const _PublishItemSheet({
    required this.service,
    this.product,
  });

  final MarketplaceService service;
  final MarketplaceProduct? product;

  @override
  State<_PublishItemSheet> createState() => _PublishItemSheetState();
}

class _PublishItemSheetState extends State<_PublishItemSheet> {
  static const List<String> _categories = [
    'Textbooks',
    'Electronics',
    'Furniture',
    'Services',
  ];

  late final TextEditingController _titleController = TextEditingController(
    text: widget.product?.title ?? '',
  );
  late final TextEditingController _priceController = TextEditingController(
    text: widget.product?.price ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.product?.description ?? '');
  late final TextEditingController _contactController = TextEditingController(
    text: widget.product?.sellerContact ?? '',
  );

  late String _category;
  XFile? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.product?.category;
    _category = current != null && _categories.contains(current)
        ? current
        : _categories.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (widget.product == null) {
        await widget.service.publishProduct(
          title: _titleController.text,
          description: _descriptionController.text,
          category: _category,
          price: _priceController.text,
          contactInfo: _contactController.text,
          image: _image,
        );
      } else {
        await widget.service.updateProduct(
          productId: widget.product!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          category: _category,
          price: _priceController.text,
          contactInfo: _contactController.text,
          image: _image,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.product == null
                ? 'Product published.'
                : 'Product updated.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save product. $error')),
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.product == null ? 'Publish item' : 'Edit item',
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
            TextField(
              key: const Key('item_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Item title'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('marketplace_price_field'),
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price',
                hintText: 'Leave empty for exchange',
              ),
              keyboardType: TextInputType.number,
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
            TextField(
              key: const Key('marketplace_description_field'),
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('marketplace_contact_field'),
              controller: _contactController,
              decoration: const InputDecoration(
                labelText: 'Contact information',
                hintText: 'Email, phone number, or link',
              ),
            ),
            const SizedBox(height: 16),
            if (widget.product != null &&
                CampusProfileService.isUsableImageUrl(
                    widget.product!.imageUrls.isNotEmpty
                        ? widget.product!.imageUrls.first
                        : null))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Current photo is kept unless you choose a new one.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            PhotoAttachmentPicker(
              onChanged: (file) => _image = file,
            ),
            if (_isSaving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.maxFinite,
              child: ElevatedButton(
                key: const Key('submit_marketplace_item'),
                onPressed: _isSaving ? null : _submit,
                child: Text(widget.product == null ? 'Publish item' : 'Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
