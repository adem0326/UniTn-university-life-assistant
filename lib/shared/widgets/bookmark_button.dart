import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../features/bookmarks/data/bookmark_item.dart';
import '../../features/bookmarks/data/bookmark_service.dart';

class BookmarkButton extends StatefulWidget {
  const BookmarkButton({
    super.key,
    required this.type,
    required this.itemId,
    this.service,
    this.buttonKey,
  });

  final BookmarkType type;
  final String itemId;
  final BookmarkService? service;
  final Key? buttonKey;

  @override
  State<BookmarkButton> createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State<BookmarkButton> {
  late final BookmarkService _service = widget.service ?? BookmarkService();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _service.authStateChanges,
      builder: (context, authSnapshot) {
        final uid = authSnapshot.data?.uid;
        if (uid == null || uid.trim().isEmpty) {
          return _buildButton(
            saved: false,
            onPressed: () => _showMessage('Sign in to save items.'),
          );
        }

        return StreamBuilder<Set<String>>(
          stream: _service.watchIds(widget.type, uid),
          initialData: const <String>{},
          builder: (context, bookmarkSnapshot) {
            final saved =
                bookmarkSnapshot.data?.contains(widget.itemId) ?? false;
            return _buildButton(
              saved: saved,
              onPressed: _busy ? null : () => _toggle(saved),
            );
          },
        );
      },
    );
  }

  Widget _buildButton({required bool saved, required VoidCallback? onPressed}) {
    return IconButton(
      key:
          widget.buttonKey ??
          Key('bookmark_${widget.type.name}_${widget.itemId}'),
      tooltip: saved ? 'Remove saved item' : 'Save item',
      onPressed: onPressed,
      icon: Icon(
        saved ? Icons.bookmark : Icons.bookmark_border,
        color: saved ? AppColors.primary : AppColors.textSecondary,
      ),
    );
  }

  Future<void> _toggle(bool saved) async {
    setState(() => _busy = true);
    try {
      await _service.toggle(widget.type, widget.itemId);
    } on Object catch (error) {
      if (mounted) _showMessage('Could not update bookmarks. $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}
