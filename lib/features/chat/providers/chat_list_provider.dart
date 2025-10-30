// lib/features/chat/providers/chat_list_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../chat_summary.dart';
import '../models/bot_user.dart';
import '../services/chat_service.dart';
import 'chat_service_provider.dart';
import '../../authentication/providers/user_provider.dart'; // Import this

final chatListProvider = FutureProvider<List<ChatSummary>>((ref) async {
  final chatService = ref.watch(chatServiceProvider);
  final userData = await ref.watch(userDataProvider.future);

  if (userData == null) {
    throw Exception('User data not found');
  }

  final String currentUserId = userData.id;

  // Fetch the list of regular chat summaries
  List<ChatSummary> chatSummaries = await chatService.getChatSummaries(currentUserId);


  return chatSummaries;
});
