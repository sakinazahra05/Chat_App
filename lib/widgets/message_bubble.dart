import 'package:flutter/material.dart';

import '../models/message_model.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onDeleteForEveryone;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.onDeleteForMe,
    this.onDeleteForEveryone,
  });

  @override
  Widget build(BuildContext context) {
    final isDeleted = message.text.trim().isEmpty;

    return Align(
      alignment:
      isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          _showDeleteMenu(context);
        },
        child: Container(
          margin: EdgeInsets.only(
            left: isMe ? 55 : 10,
            right: isMe ? 10 : 55,
            top: 3,
            bottom: 3,
          ),
          padding: const EdgeInsets.fromLTRB(
            13,
            9,
            10,
            7,
          ),
          decoration: BoxDecoration(
            color: isMe
                ? Theme.of(context).colorScheme.primary
                : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(
                isMe ? 18 : 5,
              ),
              bottomRight: Radius.circular(
                isMe ? 5 : 18,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.04),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  isDeleted
                      ? 'This message was deleted'
                      : message.text,
                  style: TextStyle(
                    color: isMe
                        ? Colors.white
                        : Colors.black87,
                    fontSize: 15,
                    fontStyle: isDeleted
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              _buildTimeAndStatus(context),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TIME + READ RECEIPTS
  // ============================================================

  Widget _buildTimeAndStatus(
      BuildContext context,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatTime(message.timestamp.toDate()),
          style: TextStyle(
            fontSize: 10,
            color: isMe
                ? Colors.white70
                : Colors.grey.shade500,
          ),
        ),

        if (isMe) ...[
          const SizedBox(width: 4),
          _buildStatusTicks(),
        ],
      ],
    );
  }

  Widget _buildStatusTicks() {
    switch (message.status) {
    // --------------------------------------------
    // SENT = one grey/white tick
    // --------------------------------------------
      case MessageStatus.sent:
        return const Icon(
          Icons.done,
          size: 16,
          color: Colors.white70,
        );

    // --------------------------------------------
    // DELIVERED = two grey/white ticks
    // --------------------------------------------
      case MessageStatus.delivered:
        return const Icon(
          Icons.done_all,
          size: 16,
          color: Colors.white70,
        );

    // --------------------------------------------
    // READ = two blue ticks
    // --------------------------------------------
      case MessageStatus.read:
        return const Icon(
          Icons.done_all,
          size: 16,
          color: Colors.lightBlueAccent,
        );
    }
  }

  // ============================================================
  // DELETE MENU
  // ============================================================

  void _showDeleteMenu(
      BuildContext context,
      ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  margin: const EdgeInsets.only(
                    bottom: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius:
                    BorderRadius.circular(10),
                  ),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                  ),
                  title: const Text(
                    'Delete for me',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onDeleteForMe?.call();
                  },
                ),

                if (isMe &&
                    onDeleteForEveryone != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever_rounded,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Delete for everyone',
                      style: TextStyle(
                        color: Colors.red,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      onDeleteForEveryone?.call();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour == 0
        ? 12
        : time.hour > 12
        ? time.hour - 12
        : time.hour;

    final minute =
    time.minute.toString().padLeft(2, '0');

    final period =
    time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }
}