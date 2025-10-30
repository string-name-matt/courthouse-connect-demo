// lib/features/chat/providers/chat_service_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chat_service.dart';

// ChatServiceProvider to expose the ChatService instance
final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});
