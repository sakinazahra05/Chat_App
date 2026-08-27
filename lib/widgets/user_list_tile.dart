import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/user_model.dart';
import 'user_avatar.dart';

class UserListTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;
  final String? trailingText;
  final int unreadCount;
  final String? lastMessage;
  final DateTime? lastMessageTime;

  const UserListTile({
    super.key,
    required this.user,
    required this.onTap,
    this.trailingText,
    this.unreadCount = 0,
    this.lastMessage,
    this.lastMessageTime,
  });

  String _statusText() {
    if (user.isOnline) {
      return 'online';
    }

    if (user.lastSeen != null) {
      return 'last seen ${timeago.format(user.lastSeen!.toDate())}';
    }

    return user.about;
  }

  String _timeText() {
    if (lastMessageTime == null) {
      return '';
    }

    final now = DateTime.now();
    final date = lastMessageTime!;

    if (now.year == date.year &&
        now.month == date.month &&
        now.day == date.day) {
      final hour =
      date.hour.toString().padLeft(2, '0');

      final minute =
      date.minute.toString().padLeft(2, '0');

      return '$hour:$minute';
    }

    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final displaySubtitle =
    lastMessage != null && lastMessage!.isNotEmpty
        ? lastMessage!
        : _statusText();

    return ListTile(
      onTap: onTap,

      leading: UserAvatar(
        name: user.name,
        showOnlineDot: true,
        isOnline: user.isOnline,
      ),

      title: Text(
        user.name,
        style: TextStyle(
          fontWeight:
          unreadCount > 0
              ? FontWeight.bold
              : FontWeight.w600,
        ),
      ),

      subtitle: Text(
        displaySubtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: unreadCount > 0
              ? Colors.black87
              : Colors.grey.shade600,
          fontWeight:
          unreadCount > 0
              ? FontWeight.w500
              : FontWeight.normal,
        ),
      ),

      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_timeText().isNotEmpty)
            Text(
              _timeText(),
              style: TextStyle(
                fontSize: 12,
                color: unreadCount > 0
                    ? Colors.green
                    : Colors.grey.shade600,
                fontWeight:
                unreadCount > 0
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),

          if (unreadCount > 0) ...[
            const SizedBox(height: 5),
            Container(
              constraints: const BoxConstraints(
                minWidth: 22,
                minHeight: 22,
              ),
              padding:
              const EdgeInsets.symmetric(horizontal: 6),
              decoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                unreadCount > 99
                    ? '99+'
                    : unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}