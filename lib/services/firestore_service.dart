import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import 'local_message_service.dart';

class FirestoreService {
  final FirebaseFirestore _db =
      FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>
  get _users => _db.collection('users');

  CollectionReference<Map<String, dynamic>>
  get _chats => _db.collection('chats');

  // ============================================================
  // USERS
  // ============================================================

  Stream<List<UserModel>> allUsers(String myUid) {
    return _users.orderBy('name').snapshots().map(
          (snap) => snap.docs
          .map(
            (doc) => UserModel.fromDoc(doc),
      )
          .where(
            (user) => user.uid != myUid,
      )
          .toList(),
    );
  }

  Stream<UserModel> userStream(String uid) {
    return _users.doc(uid).snapshots().map(
          (doc) => UserModel.fromDoc(doc),
    );
  }

  Future<void> updateProfile(
      String uid, {
        String? name,
        String? about,
      }) async {
    final data = <String, dynamic>{};

    if (name != null) {
      data['name'] = name.trim();
    }

    if (about != null) {
      data['about'] = about.trim();
    }

    if (data.isEmpty) return;

    await _users.doc(uid).update(data);
  }

  Future<void> setOnlineStatus(
      String uid,
      bool isOnline,
      ) async {
    await _users.doc(uid).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveFcmToken(
      String uid,
      String token,
      ) async {
    await _users.doc(uid).update({
      'fcmToken': token,
    });
  }

  // ============================================================
  // CHAT
  // ============================================================

  Future<String> getOrCreateChat(
      String uidA,
      String uidB,
      ) async {
    final chatId =
    ChatModel.chatIdFor(uidA, uidB);

    final chatRef = _chats.doc(chatId);

    final doc = await chatRef.get();

    if (!doc.exists) {
      await chatRef.set({
        'participants': [
          uidA,
          uidB,
        ],
        'lastMessage': '',
        'lastMessageTime': null,
        'lastMessageSenderId': '',
        'typing': {
          uidA: false,
          uidB: false,
        },
        'unreadCounts': {
          uidA: 0,
          uidB: 0,
        },
      });
    } else {
      final data = doc.data() ?? {};

      if (!data.containsKey('unreadCounts')) {
        await chatRef.update({
          'unreadCounts': {
            uidA: 0,
            uidB: 0,
          },
        });
      }

      if (!data.containsKey('typing')) {
        await chatRef.update({
          'typing': {
            uidA: false,
            uidB: false,
          },
        });
      }
    }

    return chatId;
  }

  Stream<List<ChatModel>> userChats(
      String uid,
      ) {
    return _chats
        .where(
      'participants',
      arrayContains: uid,
    )
        .snapshots()
        .map((snapshot) {
      final chats = snapshot.docs
          .map(
            (doc) => ChatModel.fromDoc(doc),
      )
          .toList();

      chats.sort((a, b) {
        final aTime =
            a.lastMessageTime
                ?.millisecondsSinceEpoch ??
                0;

        final bTime =
            b.lastMessageTime
                ?.millisecondsSinceEpoch ??
                0;

        return bTime.compareTo(aTime);
      });

      return chats;
    });
  }

  Stream<ChatModel> chatStream(
      String chatId,
      ) {
    return _chats.doc(chatId).snapshots().map(
          (doc) => ChatModel.fromDoc(doc),
    );
  }

  Future<void> setTyping(
      String chatId,
      String uid,
      bool isTyping,
      ) async {
    await _chats.doc(chatId).update({
      'typing.$uid': isTyping,
    });
  }

  // ============================================================
  // MESSAGES
  //
  // LOCAL CACHE FIRST
  // THEN FIREBASE
  // ============================================================

  Stream<List<MessageModel>> messages(
      String chatId,
      String myUid,
      ) async* {
    // ----------------------------------------------------------
    // 1. LOAD LOCAL CACHE FIRST
    // ----------------------------------------------------------

    try {
      final localMessages =
      await LocalMessageService.getMessages(
        chatId,
      );

      final visibleLocal = localMessages
          .where(
            (message) =>
        !message.deletedFor.contains(myUid),
      )
          .toList();

      if (visibleLocal.isNotEmpty) {
        yield visibleLocal;
      }
    } catch (e) {
      // Local cache failure should never stop Firebase.
    }

    // ----------------------------------------------------------
    // 2. LISTEN TO FIREBASE
    // ----------------------------------------------------------

    await for (final snapshot in _chats
        .doc(chatId)
        .collection('messages')
        .orderBy(
      'timestamp',
      descending: true,
    )
        .snapshots()) {
      final firebaseMessages = snapshot.docs
          .map(
            (doc) => MessageModel.fromDoc(doc),
      )
          .toList();

      // --------------------------------------------------------
      // 3. SAVE FIREBASE DATA LOCALLY
      // --------------------------------------------------------

      try {
        await LocalMessageService.saveMessages(
          chatId,
          firebaseMessages,
        );
      } catch (e) {
        // Cache failure should not break chat.
      }

      // --------------------------------------------------------
      // 4. FILTER DELETED MESSAGES
      // --------------------------------------------------------

      final visibleMessages = firebaseMessages
          .where(
            (message) =>
        !message.deletedFor.contains(myUid),
      )
          .toList();

      yield visibleMessages;
    }
  }

  // ============================================================
  // SEND MESSAGE
  // ============================================================

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final cleanText = text.trim();

    if (cleanText.isEmpty) return;

    final chatRef = _chats.doc(chatId);

    final messageRef =
    chatRef.collection('messages').doc();

    final batch = _db.batch();

    batch.set(
      messageRef,
      {
        'senderId': senderId,
        'receiverId': receiverId,
        'text': cleanText,
        'timestamp':
        FieldValue.serverTimestamp(),
        'status': 'sent',
        'deletedFor': <String>[],
      },
    );

    batch.update(
      chatRef,
      {
        'lastMessage': cleanText,
        'lastMessageTime':
        FieldValue.serverTimestamp(),
        'lastMessageSenderId': senderId,
        'typing.$senderId': false,
        'unreadCounts.$receiverId':
        FieldValue.increment(1),
      },
    );

    // Firestore automatically queues this write
    // if the device is temporarily offline.
    await batch.commit();
  }

  // ============================================================
  // DELIVERED
  // ============================================================

  Future<void> markMessagesAsDelivered(
      String chatId,
      String myUid,
      ) async {
    final snapshot = await _chats
        .doc(chatId)
        .collection('messages')
        .where(
      'receiverId',
      isEqualTo: myUid,
    )
        .get();

    final batch = _db.batch();

    bool changed = false;

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final status =
          data['status']?.toString() ?? 'sent';

      if (status == 'sent') {
        batch.update(
          doc.reference,
          {
            'status': 'delivered',
          },
        );

        changed = true;
      }
    }

    if (changed) {
      await batch.commit();
    }
  }

  // ============================================================
  // READ
  // ============================================================

  Future<void> markMessagesAsRead(
      String chatId,
      String myUid,
      ) async {
    final chatRef = _chats.doc(chatId);

    final snapshot = await chatRef
        .collection('messages')
        .where(
      'receiverId',
      isEqualTo: myUid,
    )
        .get();

    final batch = _db.batch();

    bool changed = false;

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final status =
          data['status']?.toString() ?? 'sent';

      if (status == 'sent' ||
          status == 'delivered') {
        batch.update(
          doc.reference,
          {
            'status': 'read',
          },
        );

        changed = true;
      }
    }

    // Always clear unread count.
    batch.update(
      chatRef,
      {
        'unreadCounts.$myUid': 0,
      },
    );

    await batch.commit();

    if (!changed) {
      return;
    }
  }

  // ============================================================
  // DELETE FOR ME
  // ============================================================

  Future<void> deleteForMe(
      String chatId,
      String messageId,
      String myUid,
      ) async {
    await _chats
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .update({
      'deletedFor':
      FieldValue.arrayUnion([myUid]),
    });
  }

  // ============================================================
  // DELETE FOR EVERYONE
  // ============================================================

  Future<void> deleteForEveryone(
      String chatId,
      String messageId,
      ) async {
    await _chats
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Future<List<MessageModel>> searchInChat(
      String chatId,
      String query,
      ) async {
    final q = query.toLowerCase().trim();

    if (q.isEmpty) return [];

    final snapshot = await _chats
        .doc(chatId)
        .collection('messages')
        .orderBy(
      'timestamp',
      descending: true,
    )
        .get();

    return snapshot.docs
        .map(
          (doc) => MessageModel.fromDoc(doc),
    )
        .where(
          (message) => message.text
          .toLowerCase()
          .contains(q),
    )
        .toList();
  }
}