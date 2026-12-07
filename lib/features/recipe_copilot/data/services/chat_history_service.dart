import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatMessage {
  const ChatMessage(
      {required this.role, required this.content, required this.createdAt});

  final String role;
  final String content;
  final DateTime createdAt;
}

class ChatHistoryService {
  String? get _key {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? null : 'recipe_chat_$uid';
  }

  Future<List<ChatMessage>> load() async {
    final key = _key;
    if (key == null) return [];
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      final cutoff = DateTime.now().subtract(const Duration(hours: 24));
      final messages = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map((item) => ChatMessage(
                role: item['role'] as String,
                content: item['content'] as String,
                createdAt: DateTime.parse(item['createdAt'] as String),
              ))
          .where((item) => item.createdAt.isAfter(cutoff))
          .toList();
      await save(messages);
      return messages;
    } catch (_) {
      await prefs.remove(key);
      return [];
    }
  }

  Future<void> save(List<ChatMessage> messages) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        key,
        jsonEncode(messages
            .where((item) => item.createdAt
                .isAfter(DateTime.now().subtract(const Duration(hours: 24))))
            .toList()
            .reversed
            .take(40)
            .toList()
            .reversed
            .map((item) => {
                  'role': item.role,
                  'content': item.content,
                  'createdAt': item.createdAt.toIso8601String(),
                })
            .toList()));
  }
}
