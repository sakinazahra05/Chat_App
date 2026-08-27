import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/chat_model.dart';
import '../../providers/providers.dart';
import '../../widgets/user_list_tile.dart';
import '../chat/chat_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(currentUidProvider);
    final users = ref.watch(allUsersProvider).value ?? <dynamic>[];
    final chats = ref.watch(userChatsProvider).value ?? <ChatModel>[];

    final query = _query.trim().toLowerCase();

    final matchedUsers = query.isEmpty
        ? <dynamic>[]
        : users
        .where(
          (user) =>
      user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query),
    )
        .toList();

    final matchedChats = query.isEmpty
        ? <ChatModel>[]
        : chats
        .where(
          (chat) => chat.lastMessage.toLowerCase().contains(query),
    )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (value) {
            setState(() {
              _query = value;
            });
          },
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search people or messages...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
        ),
      ),
      body: query.isEmpty
          ? const Center(
        child: Text('Search for people or messages'),
      )
          : ListView(
        children: [
          if (matchedUsers.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'People',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...matchedUsers.map(
                  (user) => UserListTile(
                user: user,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        otherUser: user,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (matchedChats.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Messages',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...matchedChats.map((chat) {
              final otherUid = chat.participants.firstWhere(
                    (id) => id != myUid,
                orElse: () => '',
              );

              if (otherUid.isEmpty) {
                return const SizedBox.shrink();
              }

              final otherUserAsync =
              ref.watch(userStreamProvider(otherUid));

              return otherUserAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (otherUser) {
                  return UserListTile(
                    user: otherUser,
                    trailingText: 'in chat',
                    onTap: () {
                      ref
                          .read(chatSearchQueryProvider.notifier)
                          .state = _query;

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            otherUser: otherUser,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            }),
          ],
          if (matchedUsers.isEmpty && matchedChats.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No results'),
              ),
            ),
        ],
      ),
    );
  }
}