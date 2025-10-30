import 'package:cached_network_image/cached_network_image.dart';
import 'package:ch_connect/features/chat/providers/chat_list_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/user_model.dart';
import 'chat_summary.dart';

typedef ConversationSelectedCallback = void Function(UserModel user);
typedef ChatbotSelectedCallback = VoidCallback;
typedef CourtneysCornerCallback = VoidCallback;

class ChatList extends ConsumerWidget {
  final ConversationSelectedCallback onConversationSelected;
  final ChatbotSelectedCallback onChatbotSelected;
  final CourtneysCornerCallback onCourtneysCorner;
  final bool isBetaTester;

  const ChatList({
    Key? key,
    required this.onConversationSelected,
    required this.onChatbotSelected,
    required this.onCourtneysCorner,
    required this.isBetaTester,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatListAsyncValue = ref.watch(chatListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.black12)),
          ),
        ),
        Expanded(
          child: chatListAsyncValue.when(
            data: (chatSummaries) {
              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: chatSummaries.length + 1,
                separatorBuilder: (_, __) =>
                    const Divider(indent: 70, endIndent: 16),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildChatbotTile(index);
                  } else {
                    final chatSummary = chatSummaries[index - 1];
                    return _buildChatSummaryTile(chatSummary, index);
                  }
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('Error: $error')),
          ),
        ),
      ],
    );
  }

  Widget _buildChatbotTile(int index) {
    return ListTile(
      leading: const CircleAvatar(
        radius: 28,
        backgroundImage: AssetImage('assets/images/courtney_profile.png'),
      ),
      title: const Text(
        'Courtney',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: const Text(
        'Ask me anything about working at Courthouse!',
        style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
      ),
      trailing:
          const Icon(Icons.mark_chat_unread_outlined, color: Colors.blueGrey),
      onTap: onChatbotSelected,
    ).animate().fadeIn(duration: 300.ms, delay: (index * 100).ms).slide(
          begin: const Offset(-0.1, 0),
          duration: 300.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _buildChatSummaryTile(ChatSummary chatSummary, int index) {
    final user = chatSummary.user;

    if (user is UserModel) {
      return ListTile(
        leading: CircleAvatar(
          radius: 26,
          backgroundImage: _getImageProvider(user.profilePictureUrl),
        ),
        title: Text(
          user.firstName,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          chatSummary.lastMessage,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style:
              const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
        ),
        trailing: Text(
          _formatTimestamp(chatSummary.timestamp),
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        onTap: () => onConversationSelected(user),
      ).animate().fadeIn(duration: 300.ms, delay: (index * 100).ms).slide(
          begin: const Offset(-0.1, 0),
          duration: 300.ms,
          curve: Curves.easeOut);
    } else {
      debugPrint('User at index $index is not a UserModel.');
      return const SizedBox.shrink();
    }
  }

  ImageProvider _getImageProvider(String url) {
    if (url.startsWith('http')) {
      return CachedNetworkImageProvider(url);
    } else {
      return AssetImage(url);
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return DateFormat('MM/dd/yy').format(timestamp);
    } else if (difference.inDays >= 1) {
      return DateFormat('EEE').format(timestamp);
    } else {
      return DateFormat('h:mm a').format(timestamp);
    }
  }
}
