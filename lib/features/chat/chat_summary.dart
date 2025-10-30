import '../../../models/base_user.dart';

class ChatSummary {
  final BaseUser user;
  final String lastMessage;
  final DateTime timestamp;
  final bool isBot;

  ChatSummary({
    required this.user,
    required this.lastMessage,
    required this.timestamp,
    this.isBot = false,
  });
}
