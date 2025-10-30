import 'package:flutter/material.dart';

import '../../../models/user_model.dart';
import '../chatbot/screens/chatbot_screen.dart';
import 'chat_list.dart';
import 'chat_screen.dart';

class ChatPanel extends StatelessWidget {
  final bool isChatListVisible;
  final bool isChatbotSelected;
  final bool isDesktopChatVisible;
  final double chatDrawerWidth;
  final AnimationController animationController;
  final UserModel? selectedUserForDesktopChat;
  final VoidCallback toggleChatList;
  final Function(UserModel user) onConversationSelected;
  final VoidCallback onChatbotSelected;
  final VoidCallback onBackToChatList;
  final VoidCallback onCourtneysCorner;
  final bool isBetaTester;

  const ChatPanel({
    Key? key,
    required this.isChatListVisible,
    required this.isChatbotSelected,
    required this.isDesktopChatVisible,
    required this.chatDrawerWidth,
    required this.animationController,
    this.selectedUserForDesktopChat,
    required this.toggleChatList,
    required this.onConversationSelected,
    required this.onChatbotSelected,
    required this.onBackToChatList,
    required this.onCourtneysCorner,
    required this.isBetaTester,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animationController,
      builder: (context, _) {
        return Stack(
          children: [
            // Semi-transparent overlay
            if (isChatListVisible)
              GestureDetector(
                onTap: toggleChatList,
                child: Container(
                  color:
                      Colors.black.withOpacity(0.3 * animationController.value),
                ),
              ),
            // Sliding Panel
            Positioned(
              top: 0,
              bottom: 0,
              right: -chatDrawerWidth +
                  (chatDrawerWidth * animationController.value),
              child: SizedBox(
                width: chatDrawerWidth,
                child: Material(
                  color: Colors.white,
                  elevation: 16,
                  child: Column(
                    children: [
                      // Custom Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 12.0),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4.0,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          // Add this to separate the elements
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isDesktopChatVisible
                                        ? Icons.arrow_back
                                        : Icons.close,
                                    color: Colors.black,
                                    size: 20, // Optional: set icon size
                                  ),
                                  onPressed: () {
                                    if (isDesktopChatVisible) {
                                      onBackToChatList();
                                    } else {
                                      toggleChatList();
                                    }
                                  },
                                ),
                                if (isDesktopChatVisible)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: CircleAvatar(
                                      radius: 28,
                                      backgroundImage: isChatbotSelected
                                          ? const AssetImage(
                                              'assets/images/courtney_profile.png')
                                          : selectedUserForDesktopChat
                                                      ?.profilePictureUrl
                                                      .isNotEmpty ==
                                                  true
                                              ? NetworkImage(
                                                  selectedUserForDesktopChat!
                                                      .profilePictureUrl)
                                              : const AssetImage(
                                                      'assets/images/default_profile.png')
                                                  as ImageProvider,
                                      onBackgroundImageError: (_, __) =>
                                          debugPrint('Error loading avatar'),
                                    ),
                                  ),
                                Text(
                                  isDesktopChatVisible
                                      ? (isChatbotSelected
                                          ? 'Courtney'
                                          : '${selectedUserForDesktopChat?.firstName ?? ''} ${selectedUserForDesktopChat?.lastName ?? ''}')
                                      : 'Chats',
                                  style: const TextStyle(
                                    fontSize: 20.0,
                                    // Set your desired font size here
                                    fontWeight: FontWeight.bold,
                                    // Optional: set font weight
                                    color: Colors
                                        .black, // Optional: set text color
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Content Area
                      Expanded(
                        child: isDesktopChatVisible
                            ? (isChatbotSelected
                                ? const ChatbotScreen(
                                    initialQuery: '',
                                    isEmbedded: true,
                                  )
                                : selectedUserForDesktopChat != null
                                    ? ChatScreen(
                                        user: selectedUserForDesktopChat!,
                                        isEmbedded: true,
                                      )
                                    : const Center(
                                        child: Text('No conversation selected'),
                                      ))
                            : ChatList(
                                onConversationSelected: onConversationSelected,
                                onChatbotSelected: onChatbotSelected,
                                onCourtneysCorner: onCourtneysCorner,
                                isBetaTester: isBetaTester,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCourtneyPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            "Courtney is currently in progress.",
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onCourtneysCorner,
            child: const Text("Go to Courtney's Corner"),
          ),
        ],
      ),
    );
  }
}
