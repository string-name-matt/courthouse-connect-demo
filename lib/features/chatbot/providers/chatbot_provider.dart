// chatbot_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../chatbot_state.dart';
import '../services/chatbot_service.dart';
import 'chatbot_notifier.dart';

final chatbotServiceProvider = Provider((ref) => ChatbotService());

final chatbotProvider = StateNotifierProvider<ChatbotNotifier, ChatbotState>((ref) {
  final chatbotService = ref.watch(chatbotServiceProvider);
  return ChatbotNotifier(chatbotService);
});
