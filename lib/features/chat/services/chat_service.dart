import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/message_model.dart' as model;
import '../../../models/message_model.dart';
import '../../../models/user_model.dart';
import '../../../services/email_alias_lookup.dart';
import '../chat_summary.dart';
import '../models/bot_user.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Send a message between two users
  Future<void> sendMessage(
    String chatId,
    String senderId,
    String receiverId,
    String content,
  ) async {
    try {
      final messageId = _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc()
          .id;

      final message = model.Message(
        id: messageId,
        senderId: senderId,
        content: content,
        timestamp: DateTime.now(),
        isRead: false,
        role: model.MessageRole.user,
        pairId: 'pairId',
      );

      // Debugging: print the details before sending the message
      print('Attempting to send message...');
      print('Chat ID: $chatId');
      print('Message Content: ${message.content}');
      print('Generated Message ID: $messageId');

      // Add the message to Firestore
      await _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toMap());

      print('Message successfully sent!');
    } catch (e, stacktrace) {
      print('Error sending message: $e');
      print('Stacktrace: $stacktrace');
      rethrow;
    }
  }

  // Fetch or create a chat between two users
  Future<String> _getOrCreateChat(String senderId, String receiverId) async {
    try {
      // Find an existing chat between the two participants
      final chatQuery = await _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .where('participants', arrayContains: senderId)
          .get();

      for (var chatDoc in chatQuery.docs) {
        List<dynamic> participants = chatDoc['participants'];
        if (participants.contains(receiverId)) {
          return chatDoc.id;
        }
      }

      // If no chat found, create a new one
      final newChatRef = await _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .add({
        'participants': [senderId, receiverId],
        'created_at': DateTime.now(),
      });

      print("Created new chat document with ID: ${newChatRef.id}");
      return newChatRef.id;
    } catch (e) {
      print('Error finding or creating chat: $e');
      rethrow;
    }
  }

  // Fetch chat messages between two users
  Stream<List<Message>> getChatMessages(String chatId) {
    try {
      return _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) =>
              snapshot.docs.map((doc) => Message.fromFirestore(doc)).toList());
    } catch (e) {
      print('Error getting chat messages: $e');
      rethrow;
    }
  }

  // Fetch the chat summaries for a user
  Future<List<ChatSummary>> getChatSummaries(String currentUserId) async {
    try {
      // Step 1: Fetch chats involving the current user except Courtney
      final chatDocs = await _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .where('participants', arrayContains: currentUserId)
          .get();

      // Iterate over each chat document to create ChatSummary instances
      final chatSummaries = await Future.wait(chatDocs.docs.map((doc) async {
        List<dynamic> participants = doc['participants'];
        final otherUserId = participants
            .firstWhere((id) => id != currentUserId && id != 'courtney_bot');

        final lookup = EmailAliasLookup();
        final userDocRef = await lookup.resolveUserDocRefForEmail(otherUserId.contains('@') ? otherUserId.toLowerCase() : otherUserId);
        final userDoc = await userDocRef.get();
        // TODO: remove legacy fallback once dualWriteDuringMigration=false
        final user = UserModel.fromFirestore(userDoc);

        // Get the last message in the chat
        final lastMessageQuery = await doc.reference
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        String lastMessageContent = "No messages yet.";
        DateTime lastMessageTimestamp = doc['created_at'].toDate();

        if (lastMessageQuery.docs.isNotEmpty) {
          final lastMessageDoc = lastMessageQuery.docs.first;
          final lastMessage = Message.fromFirestore(lastMessageDoc);
          lastMessageContent = lastMessage.content;
          lastMessageTimestamp = lastMessage.timestamp;
        }

        // Create and return a ChatSummary instance
        return ChatSummary(
          user: user,
          lastMessage: lastMessageContent,
          timestamp: lastMessageTimestamp,
        );
      }).toList());

      // Step 2: Fetch or create Courtney's chat
      BotUser courtneyBot = BotUser(
        firstName: 'Courtney',
        profilePictureUrl: 'assets/images/courtney_profile.png',
        id: 'courtney_bot',
      );

      // Find or create the chat document with Courtney
      final courtneyChatQuery = await _firestore
          .collection('businesses/courthouse_club_fitness/chats')
          .where('participants', arrayContains: currentUserId)
          .get();

      final courtneyChatDocs = courtneyChatQuery.docs.where((doc) {
        return (doc['participants'] as List<dynamic>).contains('courtney_bot');
      }).toList();

      if (courtneyChatDocs.isNotEmpty) {
        // Get the last message in the chat with Courtney
        final lastMessageQuery = await courtneyChatDocs.first.reference
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        String lastMessageContent = 'How can I assist you today?';
        DateTime lastMessageTimestamp =
            courtneyChatDocs.first['created_at'].toDate();

        if (lastMessageQuery.docs.isNotEmpty) {
          final lastMessageDoc = lastMessageQuery.docs.first;
          final lastMessage = Message.fromFirestore(lastMessageDoc);
          lastMessageContent = lastMessage.content;
          lastMessageTimestamp = lastMessage.timestamp;
        }

        ChatSummary courtneySummary = ChatSummary(
          user: courtneyBot,
          lastMessage: lastMessageContent,
          timestamp: lastMessageTimestamp,
          isBot: true,
        );

        // Insert Courtney's chat summary at the start of the list
        chatSummaries.insert(0, courtneySummary);
      } else {
        // If no chat exists, create a summary with no messages
        ChatSummary courtneySummary = ChatSummary(
          user: courtneyBot,
          lastMessage: 'How can I assist you today?',
          timestamp: DateTime.now(),
          isBot: true,
        );

        // Insert Courtney's chat summary at the start of the list
        chatSummaries.insert(0, courtneySummary);
      }

      return chatSummaries;
    } catch (e) {
      print('Error getting chat summaries: $e');
      rethrow;
    }
  }
}
