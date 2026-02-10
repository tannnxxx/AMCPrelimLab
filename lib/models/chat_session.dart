import 'dart:convert';
import 'chat_message.dart';

class ChatSession {
  final String id;
  final String topic;
  final List<ChatMessage> messages;
  final DateTime createdAt;

  ChatSession({
    required this.id,
    required this.topic,
    required this.messages,
    required this.createdAt,
  });

  static String encodeHistory(List<ChatSession> history) {
    final List<Map<String, dynamic>> sessionList = history.map((session) {
      return {
        'id': session.id,
        'topic': session.topic,
        'messages': session.messages.map((msg) => msg.toJson()).toList(),
        'createdAt': session.createdAt.toIso8601String(),
      };
    }).toList();
    return jsonEncode(sessionList);
  }

  static List<ChatSession> decodeHistory(String historyData) {
    final List<dynamic> sessionList = jsonDecode(historyData);
    return sessionList.map((sessionData) {
      return ChatSession(
        id: sessionData['id'],
        topic: sessionData['topic'],
        messages: (sessionData['messages'] as List<dynamic>)
            .map((msgData) => ChatMessage.fromJson(Map<String, dynamic>.from(msgData)))
            .toList(),
        createdAt: DateTime.parse(sessionData['createdAt']),
      );
    }).toList();
  }
}
