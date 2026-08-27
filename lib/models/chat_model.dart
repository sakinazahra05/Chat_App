import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final Timestamp? lastMessageTime;
  final String lastMessageSenderId;
  final Map<String, bool> typing;
  final Map<String, int> unreadCounts;

  ChatModel({
    required this.id,
    required this.participants,
    this.lastMessage = '',
    this.lastMessageTime,
    this.lastMessageSenderId = '',
    this.typing = const {},
    this.unreadCounts = const {},
  });

  static String chatIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  factory ChatModel.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data() ?? {};

    final rawTyping = data['typing'];
    final rawUnread = data['unreadCounts'];

    return ChatModel(
      id: doc.id,

      participants: List<String>.from(
        data['participants'] ?? const [],
      ),

      lastMessage: data['lastMessage'] ?? '',

      lastMessageTime:
      data['lastMessageTime'] is Timestamp
          ? data['lastMessageTime'] as Timestamp
          : null,

      lastMessageSenderId:
      data['lastMessageSenderId'] ?? '',

      typing: rawTyping is Map
          ? rawTyping.map<String, bool>(
            (key, value) => MapEntry(
          key.toString(),
          value == true,
        ),
      )
          : <String, bool>{},

      unreadCounts: rawUnread is Map
          ? rawUnread.map<String, int>(
            (key, value) => MapEntry(
          key.toString(),
          value is int ? value : 0,
        ),
      )
          : <String, int>{},
    );
  }

  int unreadFor(String uid) {
    return unreadCounts[uid] ?? 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime,
      'lastMessageSenderId': lastMessageSenderId,
      'typing': typing,
      'unreadCounts': unreadCounts,
    };
  }
}