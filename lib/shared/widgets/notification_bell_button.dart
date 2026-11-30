import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../features/notifications/data/notification_service.dart';

class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({
    super.key,
    required this.onPressed,
    this.uid,
    this.service,
    this.tooltip = 'Notifications',
    this.buttonKey,
  });

  final String? uid;
  final NotificationService? service;
  final VoidCallback onPressed;
  final String tooltip;
  final Key? buttonKey;

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  late final NotificationService _service =
      widget.service ?? NotificationService();

  @override
  Widget build(BuildContext context) {
    final uid = widget.uid;
    final countStream = uid == null || uid.trim().isEmpty
        ? Stream<int>.value(0)
        : _service.watchUnreadCount(uid);

    return StreamBuilder<int>(
      stream: countStream,
      initialData: 0,
      builder: (context, snapshot) {
        final count = snapshot.hasError ? 0 : (snapshot.data ?? 0);
        return IconButton(
          key: widget.buttonKey,
          tooltip: widget.tooltip,
          onPressed: widget.onPressed,
          icon: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: AppColors.danger,
            child: const Icon(Icons.notifications_outlined),
          ),
        );
      },
    );
  }
}
