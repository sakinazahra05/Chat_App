import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

// ============================================================
// SERVICES
// ============================================================

final authServiceProvider = Provider<AuthService>(
      (ref) => AuthService(),
);

final firestoreServiceProvider = Provider<FirestoreService>(
      (ref) => FirestoreService(),
);

final notificationServiceProvider = Provider<NotificationService>(
      (ref) => NotificationService(
    ref.read(firestoreServiceProvider),
  ),
);

// ============================================================
// AUTH
// ============================================================

final authStateProvider = StreamProvider<User?>(
      (ref) {
    return ref.watch(authServiceProvider).authStateChanges;
  },
);

final currentUidProvider = Provider<String>(
      (ref) {
    final user = ref.watch(authStateProvider).value;

    if (user == null) {
      throw StateError('No authenticated user');
    }

    return user.uid;
  },
);

// ============================================================
// USERS
// ============================================================

final allUsersProvider = StreamProvider<List<UserModel>>(
      (ref) {
    final uid = ref.watch(currentUidProvider);

    return ref
        .read(firestoreServiceProvider)
        .allUsers(uid);
  },
);

final userStreamProvider =
StreamProvider.family<UserModel, String>(
      (ref, uid) {
    return ref
        .read(firestoreServiceProvider)
        .userStream(uid);
  },
);

final userSearchQueryProvider =
StateProvider<String>((ref) => '');

final filteredUsersProvider =
Provider<List<UserModel>>(
      (ref) {
    final users =
        ref.watch(allUsersProvider).value ?? [];

    final query =
    ref.watch(userSearchQueryProvider).toLowerCase().trim();

    if (query.isEmpty) {
      return users;
    }

    return users
        .where(
          (u) =>
      u.name.toLowerCase().contains(query) ||
          u.email.toLowerCase().contains(query),
    )
        .toList();
  },
);

// ============================================================
// CHATS
// ============================================================

final userChatsProvider =
StreamProvider<List<ChatModel>>(
      (ref) {
    final uid = ref.watch(currentUidProvider);

    return ref
        .read(firestoreServiceProvider)
        .userChats(uid);
  },
);

final chatStreamProvider =
StreamProvider.family<ChatModel, String>(
      (ref, chatId) {
    return ref
        .read(firestoreServiceProvider)
        .chatStream(chatId);
  },
);

// ============================================================
// MESSAGES
// ============================================================

final messagesProvider =
StreamProvider.family<List<MessageModel>, String>(
      (ref, chatId) {
    final uid = ref.watch(currentUidProvider);

    return ref
        .read(firestoreServiceProvider)
        .messages(chatId, uid);
  },
);

final chatSearchQueryProvider =
StateProvider<String>((ref) => '');

final filteredMessagesProvider =
Provider.family<List<MessageModel>, String>(
      (ref, chatId) {
    final messages =
        ref.watch(messagesProvider(chatId)).value ?? [];

    final query =
    ref.watch(chatSearchQueryProvider).toLowerCase().trim();

    if (query.isEmpty) {
      return messages;
    }

    return messages
        .where(
          (m) => m.text.toLowerCase().contains(query),
    )
        .toList();
  },
);