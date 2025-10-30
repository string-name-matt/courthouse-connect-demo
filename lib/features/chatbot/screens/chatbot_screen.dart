// lib/features/chat/ui/chatbot_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/message_model.dart' as model;
import '../../../providers/app_user_provider.dart';
import '../chatbot_state.dart';
import '../dialogs/feedback_dialog.dart';
import '../providers/chatbot_notifier.dart';
import '../providers/chatbot_provider.dart';
import '../widgets/chat_input_field.dart';
import '../widgets/initial_chat_content.dart'; // Make sure this import is present
import '../widgets/message_bubble.dart';
import '../widgets/suggestion_row.dart';
import '../widgets/typing_indicator.dart';

class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({
    Key? key,
    required this.initialQuery,
    this.isEmbedded = false,
  }) : super(key: key);

  final String initialQuery;
  final bool isEmbedded;

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final ChatbotNotifier _chatNotifier;

  bool _showSuggestions = false;
  List<String> _shuffledSuggestions = [];

  final List<String> _allSmartSuggestions = [
    "What is the Fitness Experience?",
    "What are guest pass policies?",
    "How do I clock in and out?",
    "What is the pricing for Impact classes?",
    "How much are volleyball private lessons?",
    "How do you book Swim Lessons?",
    "How much are private swim lessons?",
    "How do I reset day use lockers?",
    "What is this weeks Monday Motivation about?",
    "How do I enroll someone with an insurance membership?",
  ];

  @override
  void initState() {
    super.initState();
    _chatNotifier = ref.read(chatbotProvider.notifier);
    _shuffleSuggestions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
      if (widget.initialQuery.isNotEmpty) {
        _chatNotifier.sendMessage(
            widget.initialQuery, ref.read(appUserProvider));
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final time = TimeOfDay.fromDateTime(timestamp);
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _shuffleSuggestions() {
    final random = [..._allSmartSuggestions]..shuffle();
    setState(() {
      _shuffledSuggestions = random;
    });
  }

  void _showFeedbackDialog(model.Message message, FeedbackType type) {
    showDialog(
      context: context,
      builder: (context) => FeedbackDialog(
        message: message,
        feedbackType: type,
      ),
    );
  }

  void _copyMessageToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text)).then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message copied to clipboard!')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatbotProvider);
    final appUser = ref.watch(appUserProvider);

    ref.listen<ChatbotState>(chatbotProvider, (_, __) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    });

    return Scaffold(
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundImage:
                        AssetImage('assets/images/courtney_profile.png'),
                  ),
                  SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Courtney',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('AI Assistant',
                          style:
                              TextStyle(fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                ],
              ),
            ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16.0),
              itemCount:
                  chatState.messages.isEmpty ? 1 : chatState.messages.length,
              itemBuilder: (context, index) {
                // --- FIX IS HERE ---
                if (chatState.messages.isEmpty) {
                  // This now correctly returns the initial content when the chat is empty.
                  return InitialChatContent(
                    shuffledSuggestions: _shuffledSuggestions,
                    onSendSuggestion: (query) {
                      _chatNotifier.sendMessage(
                          query, ref.read(appUserProvider));
                    },
                  );
                }

                final message = chatState.messages[index];
                final isUser = message.senderId == "user_id";

                return MessageBubble(
                  message: message,
                  isUser: isUser,
                  profilePicture: appUser.profilePicture,
                  formatTimestamp: _formatTimestamp,
                  onThumbsUp: () {
                    _showFeedbackDialog(message, FeedbackType.positive);
                  },
                  onThumbsDown: () {
                    _showFeedbackDialog(message, FeedbackType.negative);
                  },
                  onCopy: () {
                    _copyMessageToClipboard(message.content);
                  },
                  onReport: () {
                    _showFeedbackDialog(message, FeedbackType.report);
                  },
                );
              },
            ),
          ),
          if (chatState.isTyping) const TypingIndicator(),
          if (_showSuggestions)
            SuggestionRow(
              shuffledSuggestions: _shuffledSuggestions,
              onShuffleSuggestions: _shuffleSuggestions,
              onHideSuggestions: () => setState(() => _showSuggestions = false),
              chatNotifier: _chatNotifier,
            ),
          ChatInputField(
            messageController: _messageController,
            isTyping: chatState.isTyping,
            onToggleSuggestions: () =>
                setState(() => _showSuggestions = !_showSuggestions),
            chatNotifier: _chatNotifier,
          ),
        ],
      ),
    );
  }
}
