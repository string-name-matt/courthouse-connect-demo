import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Keep if using ref.read inside, otherwise remove

import '../../../providers/app_user_provider.dart'; // Assuming ref.read(appUserProvider) is used
import '../providers/chatbot_notifier.dart'; // Assuming sendMessage is here

class ChatInputField extends ConsumerWidget {
  const ChatInputField({
    Key? key,
    required this.messageController,
    required this.isTyping,
    required this.onToggleSuggestions,
    required this.chatNotifier,
  }) : super(key: key);

  final TextEditingController messageController;
  final bool isTyping;
  final VoidCallback onToggleSuggestions;
  final ChatbotNotifier chatNotifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.tips_and_updates),
            tooltip: 'Show suggestions',
            onPressed: onToggleSuggestions,
          ),
          Expanded(
            child: TextField(
              controller: messageController,
              maxLines: null,
              enabled: !isTyping,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 14),
              textInputAction: TextInputAction.send,
              onSubmitted: (value) {
                final trimmed = value.trim();
                if (trimmed.isNotEmpty && !isTyping) {
                  chatNotifier.sendMessage(trimmed, ref.read(appUserProvider));
                  messageController.clear();
                }
              },
              decoration: InputDecoration(
                hintText: 'Type your message…',
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12.0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.0),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blueGrey),
            onPressed: !isTyping
                ? () {
                    final messageContent = messageController.text.trim();
                    if (messageContent.isNotEmpty) {
                      chatNotifier.sendMessage(
                          messageContent, ref.read(appUserProvider));
                      messageController.clear();
                    }
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
