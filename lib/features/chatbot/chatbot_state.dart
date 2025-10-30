// chatbot_state.dart
import '../../../models/message_model.dart' as model;

class ChatbotState {
  final List<model.Message> messages;
  final bool isTyping;

  ChatbotState({required this.messages, required this.isTyping});

  // Add a copyWith method for convenience
  ChatbotState copyWith({List<model.Message>? messages, bool? isTyping}) {
    return ChatbotState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
    );
  }
}
