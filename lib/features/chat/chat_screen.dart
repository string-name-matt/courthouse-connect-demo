import 'package:ch_connect/features/chat/providers/chat_service_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/user_model.dart';
import '../../models/message_model.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final UserModel user;
  final bool isEmbedded;

  const ChatScreen({
    Key? key,
    required this.user,
    this.isEmbedded = false,
  }) : super(key: key);

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  late final String currentUserId;
  late final String chatId;

  @override
  void initState() {
    super.initState();
    currentUserId = 'currentUserId'; // Replace with actual current user ID
    chatId = _getChatId(currentUserId, widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ref.watch(chatServiceProvider);

    return Scaffold(
      appBar: widget.isEmbedded
          ? null
          : AppBar(
        backgroundColor: Colors.blueGrey.shade700,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: widget.user.profilePictureUrl.isNotEmpty
                  ? NetworkImage(widget.user.profilePictureUrl)
                  : const AssetImage('assets/images/default_profile.png')
              as ImageProvider,
            ),
            const SizedBox(width: 12),
            Text(
              "${widget.user.firstName} ${widget.user.lastName}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: chatService.getChatMessages(chatId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? [];
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16.0),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.senderId == currentUserId;
                    return _buildChatBubble(message.content, isMe);
                  },
                );
              },
            ),
          ),
          // Input Area
          _buildInputArea(false),
        ],
      ),
    );
  }

  String _getChatId(String userId1, String userId2) {
    final ids = [userId1, userId2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Widget _buildChatBubble(String message, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: const BoxConstraints(maxWidth: 250),
        decoration: BoxDecoration(
          color: isMe ? Colors.blueGrey.shade100 : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isMe ? 16 : 0),
            topRight: Radius.circular(isMe ? 0 : 16),
            bottomLeft: const Radius.circular(16),
            bottomRight: const Radius.circular(16),
          ),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: Colors.blueGrey.shade800,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea(bool isTyping) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          // Input Field
          Expanded(
            child: TextField(
              controller: _messageController,
              maxLines: null,
              enabled: !isTyping,
              textCapitalization: TextCapitalization.sentences,
              // Capitalize first letter of each sentence
              decoration: InputDecoration(
                hintText: 'Type your message...',
                filled: true,
                fillColor: Colors.blueGrey[50],
                contentPadding:
                const EdgeInsets.symmetric(vertical: 10.0, horizontal: 20.0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30.0),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          // Send Button
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blueGrey),
            onPressed: !isTyping
                ? () async {
              final content = _messageController.text.trim();
              if (content.isNotEmpty) {
                // Logic to send the message
                await ref.read(chatServiceProvider).sendMessage(
                  chatId,
                  currentUserId,
                  widget.user.id,
                  content,
                );
                _messageController.clear();
              }
            }
                : null,
          ),
        ],
      ),
    );
  }

}


