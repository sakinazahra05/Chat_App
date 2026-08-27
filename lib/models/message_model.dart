import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageStatus {
  sent,
  delivered,
  read,
}

class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String text;
  final Timestamp timestamp;
  final MessageStatus status;
  final List<String> deletedFor;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.deletedFor = const [],
  });

  // ============================================================
  // FIRESTORE
  // ============================================================

  factory MessageModel.fromDoc(
      DocumentSnapshot doc,
      ) {
    final map =
        doc.data() as Map<String, dynamic>? ?? {};

    return MessageModel(
      id: doc.id,
      senderId: map['senderId']?.toString() ?? '',
      receiverId: map['receiverId']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      timestamp: _parseTimestamp(
        map['timestamp'],
      ),
      status: _parseStatus(
        map['status'],
      ),
      deletedFor: List<String>.from(
        map['deletedFor'] ?? [],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'timestamp': timestamp,
      'status': status.name,
      'deletedFor': deletedFor,
    };
  }

  // ============================================================
  // LOCAL HIVE STORAGE
  // ============================================================

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,

      // Hive stores this as milliseconds.
      'timestamp': timestamp.millisecondsSinceEpoch,

      'status': status.name,
      'deletedFor': deletedFor,
    };
  }

  factory MessageModel.fromLocalMap(
      Map<String, dynamic> map,
      ) {
    return MessageModel(
      id: map['id']?.toString() ?? '',
      senderId:
      map['senderId']?.toString() ?? '',
      receiverId:
      map['receiverId']?.toString() ?? '',
      text: map['text']?.toString() ?? '',
      timestamp: Timestamp.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
      status: _parseStatus(
        map['status'],
      ),
      deletedFor: List<String>.from(
        map['deletedFor'] ?? [],
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  static MessageStatus _parseStatus(
      dynamic value,
      ) {
    final status = value?.toString() ?? 'sent';

    return MessageStatus.values.firstWhere(
          (item) => item.name == status,
      orElse: () => MessageStatus.sent,
    );
  }

  static Timestamp _parseTimestamp(
      dynamic value,
      ) {
    if (value is Timestamp) {
      return value;
    }

    if (value is DateTime) {
      return Timestamp.fromDate(value);
    }

    if (value is int) {
      return Timestamp.fromMillisecondsSinceEpoch(
        value,
      );
    }

    return Timestamp.now();
  }
}