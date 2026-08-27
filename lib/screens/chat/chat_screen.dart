import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../core/theme.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';
import '../../widgets/chat_input_field.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/user_avatar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final UserModel otherUser;

  const ChatScreen({
    super.key,
    required this.otherUser,
  });

  @override
  ConsumerState<ChatScreen> createState() =>
      _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  String? _chatId;

  bool _isSearchOpen = false;

  final TextEditingController _searchController =
  TextEditingController();

  bool _hasMarkedRead = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  // ============================================================
  // INITIALIZE
  // ============================================================

  Future<void> _init() async {
    try {
      final myUid = ref.read(currentUidProvider);

      final chatId = await ref
          .read(firestoreServiceProvider)
          .getOrCreateChat(
        myUid,
        widget.otherUser.uid,
      );

      if (!mounted) return;

      setState(() {
        _chatId = chatId;
      });

      // First mark messages as delivered.
      await ref
          .read(firestoreServiceProvider)
          .markMessagesAsDelivered(
        chatId,
        myUid,
      );

      // Then mark received messages as read.
      await ref
          .read(firestoreServiceProvider)
          .markMessagesAsRead(
        chatId,
        myUid,
      );

      _hasMarkedRead = true;
    } catch (e) {
      debugPrint(
        'Chat initialization error: $e',
      );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    if (_chatId != null) {
      final myUid = ref.read(currentUidProvider);

      Future.microtask(() {
        ref
            .read(firestoreServiceProvider)
            .setTyping(
          _chatId!,
          myUid,
          false,
        );
      });
    }

    _searchController.dispose();

    ref
        .read(chatSearchQueryProvider.notifier)
        .state = '';

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(currentUidProvider);

    if (_chatId == null) {
      return Scaffold(
        backgroundColor: AppColors.chatBg,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final chatId = _chatId!;

    final otherUserAsync =
    ref.watch(
      userStreamProvider(
        widget.otherUser.uid,
      ),
    );

    final chatAsync =
    ref.watch(
      chatStreamProvider(chatId),
    );

    final messages =
    ref.watch(
      filteredMessagesProvider(chatId),
    );

    final searchQuery =
    ref.watch(chatSearchQueryProvider);

    final otherUser =
        otherUserAsync.value ??
            widget.otherUser;

    final isOtherTyping =
        chatAsync.value?.typing[
        widget.otherUser.uid
        ] ==
            true;

    // Make sure messages are read after
    // the chat has been opened.
    if (!_hasMarkedRead && messages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        ref
            .read(firestoreServiceProvider)
            .markMessagesAsRead(
          chatId,
          myUid,
        );

        _hasMarkedRead = true;
      });
    }

    return Scaffold(
      backgroundColor: AppColors.chatBg,

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor:
        Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        titleSpacing: 0,

        title: _isSearchOpen
            ? _buildSearchField()
            : _buildUserHeader(
          otherUser,
          isOtherTyping,
        ),

        actions: [
          if (!_isSearchOpen)
            IconButton(
              tooltip: 'Search messages',
              icon: const Icon(
                Icons.search_rounded,
              ),
              onPressed: () {
                setState(() {
                  _isSearchOpen = true;
                });
              },
            ),

          if (_isSearchOpen)
            IconButton(
              tooltip: 'Close search',
              icon: const Icon(
                Icons.close_rounded,
              ),
              onPressed: _closeSearch,
            ),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: Column(
        children: [
          if (searchQuery.isNotEmpty)
            _buildSearchResultBar(
              searchQuery,
              messages.length,
            ),

          Expanded(
            child: messages.isEmpty
                ? _buildEmptyState(
              searchQuery,
            )
                : ListView.builder(
              reverse: true,
              padding:
              const EdgeInsets.fromLTRB(
                10,
                12,
                10,
                10,
              ),
              itemCount: messages.length,
              itemBuilder:
                  (context, index) {
                final message =
                messages[index];

                final isMe =
                    message.senderId ==
                        myUid;

                return MessageBubble(
                  message: message,
                  isMe: isMe,

                  onDeleteForMe: () async {
                    await ref
                        .read(
                      firestoreServiceProvider,
                    )
                        .deleteForMe(
                      chatId,
                      message.id,
                      myUid,
                    );
                  },

                  onDeleteForEveryone:
                  isMe
                      ? () async {
                    await ref
                        .read(
                      firestoreServiceProvider,
                    )
                        .deleteForEveryone(
                      chatId,
                      message.id,
                    );
                  }
                      : null,
                );
              },
            ),
          ),

          SafeArea(
            top: false,
            child: ChatInputField(
              onSend: (text) async {
                await ref
                    .read(
                  firestoreServiceProvider,
                )
                    .sendMessage(
                  chatId: chatId,
                  senderId: myUid,
                  receiverId:
                  widget.otherUser.uid,
                  text: text,
                );
              },
              onTypingChanged:
                  (isTyping) {
                ref
                    .read(
                  firestoreServiceProvider,
                )
                    .setTyping(
                  chatId,
                  myUid,
                  isTyping,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildUserHeader(
      UserModel user,
      bool isTyping,
      ) {
    return Row(
      children: [
        Hero(
          tag: 'avatar_${user.uid}',
          child: UserAvatar(
            name: user.name,
            radius: 19,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                user.name,
                maxLines: 1,
                overflow:
                TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight:
                  FontWeight.w700,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                _statusText(
                  user,
                  isTyping,
                ),
                maxLines: 1,
                overflow:
                TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight:
                  FontWeight.w500,
                  color: isTyping
                      ? Colors.white
                      : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SEARCH FIELD
  // ============================================================

  Widget _buildSearchField() {
    return Expanded(
      child: TextField(
        controller: _searchController,
        autofocus: true,

        onChanged: (value) {
          ref
              .read(
            chatSearchQueryProvider
                .notifier,
          )
              .state = value.trim();

          setState(() {});
        },

        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
        ),

        cursorColor: Colors.white,

        decoration:
        const InputDecoration(
          hintText:
          'Search messages...',
          hintStyle: TextStyle(
            color: Colors.white70,
          ),
          border: InputBorder.none,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Colors.white70,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SEARCH RESULT
  // ============================================================

  Widget _buildSearchResultBar(
      String query,
      int count,
      ) {
    return Container(
      width: double.infinity,
      padding:
      const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 9,
      ),
      color: Colors.white,
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 18,
            color: Theme.of(context)
                .colorScheme
                .primary,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              '$count result${count == 1 ? '' : 's'} for "$query"',
              maxLines: 1,
              overflow:
              TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight:
                FontWeight.w600,
              ),
            ),
          ),

          IconButton(
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
            ),
            onPressed: () {
              _searchController.clear();

              ref
                  .read(
                chatSearchQueryProvider
                    .notifier,
              )
                  .state = '';

              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState(
      String searchQuery,
      ) {
    final isSearching =
        searchQuery.isNotEmpty;

    return Center(
      child: Padding(
        padding:
        const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Container(
              padding:
              const EdgeInsets.all(20),
              decoration:
              BoxDecoration(
                shape:
                BoxShape.circle,
                color: Theme.of(
                  context,
                )
                    .colorScheme
                    .primary
                    .withOpacity(.10),
              ),
              child: Icon(
                isSearching
                    ? Icons.search_off_rounded
                    : Icons.chat_bubble_outline_rounded,
                size: 42,
                color: Theme.of(
                  context,
                )
                    .colorScheme
                    .primary,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              isSearching
                  ? 'No messages found'
                  : 'Start the conversation',
              style:
              const TextStyle(
                fontSize: 18,
                fontWeight:
                FontWeight.w700,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              isSearching
                  ? 'Try another keyword'
                  : 'Send a message to ${widget.otherUser.name}',
              textAlign:
              TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color:
                Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STATUS
  // ============================================================

  String _statusText(
      UserModel user,
      bool isTyping,
      ) {
    if (isTyping) {
      return 'typing...';
    }

    if (user.isOnline) {
      return '● online';
    }

    if (user.lastSeen != null) {
      return 'last seen ${timeago.format(
        user.lastSeen!.toDate(),
      )}';
    }

    return 'offline';
  }

  // ============================================================
  // CLOSE SEARCH
  // ============================================================

  void _closeSearch() {
    _searchController.clear();

    ref
        .read(
      chatSearchQueryProvider
          .notifier,
    )
        .state = '';

    setState(() {
      _isSearchOpen = false;
    });
  }
}