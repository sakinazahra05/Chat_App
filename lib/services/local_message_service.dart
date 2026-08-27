import 'package:hive_flutter/hive_flutter.dart';

import '../models/message_model.dart';

class LocalMessageService {
  static const String _boxName = 'chat_messages';

  static Box? _box;

  static Future<Box> _getBox() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.initFlutter();
      _box = await Hive.openBox(_boxName);
    }

    return _box!;
  }

  // ============================================================
  // SAVE MESSAGES FOR A CHAT
  // ============================================================

  static Future<void> saveMessages(
      String chatId,
      List<MessageModel> messages,
      ) async {
    final box = await _getBox();

    final data = messages.map((message) {
      return message.toLocalMap();
    }).toList();

    await box.put(chatId, data);
  }

  // ============================================================
  // GET CACHED MESSAGES
  // ============================================================

  static Future<List<MessageModel>> getMessages(
      String chatId,
      ) async {
    final box = await _getBox();

    final raw = box.get(chatId);

    if (raw == null) {
      return [];
    }

    final list = List<Map<String, dynamic>>.from(
      (raw as List).map(
            (item) => Map<String, dynamic>.from(item),
      ),
    );

    return list
        .map(MessageModel.fromLocalMap)
        .toList();
  }

  // ============================================================
  // CLEAR ONE CHAT
  // ============================================================

  static Future<void> clearChat(String chatId) async {
    final box = await _getBox();
    await box.delete(chatId);
  }

  // ============================================================
  // CLEAR ALL CACHED CHATS
  // ============================================================

  static Future<void> clearAll() async {
    final box = await _getBox();
    await box.clear();
  }
}