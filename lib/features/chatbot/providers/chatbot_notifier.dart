// lib/features/chat/providers/chatbot_notifier.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../models/message_model.dart' as model;
import '../../../providers/app_user_provider.dart';
import '../chatbot_state.dart';
import '../services/chatbot_service.dart';

class ChatbotNotifier extends StateNotifier<ChatbotState> {
  final ChatbotService _chatbotService;
  final TextEditingController messageController = TextEditingController();

  ChatbotNotifier(this._chatbotService)
      : super(ChatbotState(messages: [], isTyping: false));

  Future<void> sendMessage(String messageContent, AppUser appUser) async {
    final pairId = const Uuid().v4();
    messageController.clear();

    final userId = appUser.user?.id ?? 'unknown';

    final userMessage = model.Message(
      id: const Uuid().v4(),
      senderId: "user_id",
      content: messageContent,
      timestamp: DateTime.now(),
      role: model.MessageRole.user,
      isRead: true,
      pairId: pairId,
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
    );

    // Save user message
    await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('chat_history')
        .doc(userId)
        .collection('messages')
        .add(userMessage.toJson());

    await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('chat_history')
        .doc(userId)
        .set({
      'lastUpdated': Timestamp.now(),
    }, SetOptions(merge: true));

    try {
      state = state.copyWith(isTyping: true);

      print('Debug: Processing message: $messageContent');

      // 👇 Check if user is asking about a class schedule
      final knownClasses = await _chatbotService.getKnownClasses();
      final lowerContent = messageContent.toLowerCase();
      final isAskingWhat = lowerContent.startsWith('what is') ||
          lowerContent.contains('what’s') ||
          lowerContent.contains('what is a') ||
          lowerContent.contains('what is the');

      final isAskingAboutClassSchedule = RegExp(
        r"(when is|what time|schedule|offered|class time|what day|where is)",
        caseSensitive: false,
      ).hasMatch(messageContent);

      final isAskingAboutClassInfo = RegExp(
        r"(what is|tell me about|describe|info about|information on)",
        caseSensitive: false,
      ).hasMatch(messageContent);

      final matchingClass = knownClasses.firstWhere(
        (cls) {
          final className = cls['name']?.toLowerCase() ?? '';
          final aliases = cls['aliases'] ?? [];

          final matchesAlias = lowerContent.contains(className) ||
              (aliases is List &&
                  aliases.any((alias) => lowerContent.contains(alias)));

          return matchesAlias &&
              (isAskingAboutClassSchedule || isAskingAboutClassInfo);
        },
        orElse: () => {},
      );

      if (matchingClass.isNotEmpty) {
        final name = matchingClass['name'];
        final description = matchingClass['description'] ?? '';
        final classResponse = isAskingWhat && description.isNotEmpty
            ? "$name is one of our awesome classes! Here's what it's all about:\n\n$description"
            : "You can see when $name is offered by checking our live class schedules here: https://www.courthousefit.com/class-schedules";

        final redirectMessage = model.Message(
          id: const Uuid().v4(),
          senderId: "courtney_bot",
          content: classResponse,
          timestamp: DateTime.now(),
          role: model.MessageRole.assistant,
          isRead: false,
          pairId: pairId,
        );

        state = state.copyWith(
          messages: [...state.messages, redirectMessage],
          isTyping: false,
        );

        await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('chat_history')
            .doc(userId)
            .collection('messages')
            .add(redirectMessage.toJson());

        return;
      }

      // Get all relevant information
      final relevantArticles =
          await _chatbotService.getRelevantArticles(messageContent);
      final clubArticles =
          await _chatbotService.getRelevantClubArticles(messageContent);
      final employeeInfo =
          await _chatbotService.findEmployeeInfo(messageContent);

      print('Debug: Found ${relevantArticles.length} help articles');
      print('Debug: Found ${clubArticles.length} club articles');
      print('Debug: Found employee info: ${employeeInfo != null}');

      // Check if this is a work-related query
      final isWorkRelated = isWorkRelatedQuery(messageContent);
      final isMondayQuery = isMondayMotivationQuery(messageContent);

      print('Debug: Is work related: $isWorkRelated');
      print('Debug: Is Monday query: $isMondayQuery');

      // --- ENHANCED FALLBACK LOGIC (Unchanged) ---
      if (isMondayQuery && clubArticles.isEmpty) {
        await FirebaseFirestore.instance
            .collection('unmatched_chat_queries')
            .add({
          'query': messageContent,
          'timestamp': FieldValue.serverTimestamp(),
          'userId': userId,
          'isWorkRelated': true,
          'isMondayQuery': isMondayQuery,
          'reason': 'Monday Motivation query but no MM article found in range'
        });

        final fallbackMessage = model.Message(
          id: const Uuid().v4(),
          senderId: "courtney_bot",
          content:
              "Hmm, I'm looking for this week's Monday Motivation but don't have the specific content readily available right now. I've logged your question so the team can update me! You might want to check the main Courthouse Connect page or an announcement from your team.",
          timestamp: DateTime.now(),
          role: model.MessageRole.assistant,
          isRead: false,
          pairId: pairId,
        );

        state = state.copyWith(
          messages: [...state.messages, fallbackMessage],
          isTyping: false,
        );

        await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('chat_history')
            .doc(userId)
            .collection('messages')
            .add(fallbackMessage.toJson());

        return;
      }

      if (relevantArticles.isEmpty &&
          clubArticles.isEmpty &&
          employeeInfo == null) {
        if (!isWorkRelated) {
          final fallbackMessage = model.Message(
            id: const Uuid().v4(),
            senderId: "courtney_bot",
            content:
                "Haha, that's outside my Courthouse superpowers! Try asking something work-related or check with your supervisor!",
            timestamp: DateTime.now(),
            role: model.MessageRole.assistant,
            isRead: false,
            pairId: pairId,
          );

          state = state.copyWith(
            messages: [...state.messages, fallbackMessage],
            isTyping: false,
          );

          await FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('chat_history')
              .doc(userId)
              .collection('messages')
              .add(fallbackMessage.toJson());

          return;
        } else {
          await FirebaseFirestore.instance
              .collection('unmatched_chat_queries')
              .add({
            'query': messageContent,
            'timestamp': FieldValue.serverTimestamp(),
            'userId': userId,
            'isWorkRelated': true,
            'isMondayQuery': isMondayQuery,
          });

          final fallbackMessage = model.Message(
            id: const Uuid().v4(),
            senderId: "courtney_bot",
            content:
                "I don't have specific information about that in my current resources. I've logged your question so the team can help me learn! For now, your supervisor or manager might have the answer you're looking for.",
            timestamp: DateTime.now(),
            role: model.MessageRole.assistant,
            isRead: false,
            pairId: pairId,
          );

          state = state.copyWith(
            messages: [...state.messages, fallbackMessage],
            isTyping: false,
          );

          await FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('chat_history')
              .doc(userId)
              .collection('messages')
              .add(fallbackMessage.toJson());

          return;
        }
      }

      // --- Build context (Unchanged) ---
      final contextBlocks = <String>[];
      final sourceTypes = <String>[];

      if (isMondayQuery &&
          clubArticles.isNotEmpty &&
          (clubArticles.first['type'] as String?) == 'monday_motivation') {
        final mondayArticle = clubArticles.first;
        contextBlocks.add("=== THIS WEEK'S MONDAY MOTIVATION ===");
        contextBlocks.add("Title: ${mondayArticle['title']}");
        contextBlocks.add("Content: ${mondayArticle['excerpt']}");
        sourceTypes.add("Monday Motivation Article");
        print('Debug: Added Monday Motivation context');
      } else {
        if (clubArticles.isNotEmpty) {
          contextBlocks.add("=== CLUB NEWS & UPDATES ===");
          for (var article in clubArticles) {
            contextBlocks.add("Title: ${article['title']}");
            contextBlocks.add("Content: ${article['excerpt']}");
            contextBlocks.add("---");
          }
          sourceTypes.add("Club News");
        }
      }

      if (relevantArticles.isNotEmpty) {
        contextBlocks.add("=== HELP ARTICLES ===");
        for (var article in relevantArticles) {
          contextBlocks.add("Title: ${article['title']}");
          contextBlocks.add("Content: ${article['excerpt']}");
          contextBlocks.add("---");
        }
        sourceTypes.add("Help Articles");
      }

      if (employeeInfo != null) {
        contextBlocks.add("=== EMPLOYEE DIRECTORY ===");
        contextBlocks.add("Name: ${employeeInfo['name']}");
        contextBlocks.add("Job Title: ${employeeInfo['jobTitle']}");
        sourceTypes.add("Employee Directory");
      }

      final context = contextBlocks.join("\n\n");
      print('Debug: Context length: ${context.length}');
      print('Debug: Source types: $sourceTypes');

      // PROMPT UPDATED HERE
      final fullPrompt = """
You are Courtney, a helpful and enthusiastic fitness assistant at Courthouse gym. You're talking to a Courthouse employee who needs assistance. You have a bubbly personality with a touch of humor, but you're also professional and accurate.

**CRITICAL INSTRUCTIONS:**
1. **ONLY use information from the provided context below** - do NOT make up any information.
2. **ELEGANTLY INTEGRATE LINKS**: The context may contain links formatted like "[Link for 'some text': https://...]". When a link is relevant, weave its purpose into the sentence naturally and then state the full raw URL directly after. The URL itself will be made clickable by the app.
   - **GOOD EXAMPLE:** You can sign up early on our website, https://courthousefit.com/play-pickleball/#sign-up, as space is limited.
   - **BAD EXAMPLE:** Here is the [link](https://courthousefit.com/play-pickleball/#sign-up) to sign up.
   - **DO NOT** use markdown formatting like `[text](url)`.
3. **If the context contains the answer**, provide a clear, helpful response using that information.
4. **For Monday Motivation queries**: If "THIS WEEK'S MONDAY MOTIVATION" content is present in the context, focus your *entire* response on that specific content. Do not refer to other articles.
5. **Be conversational but accurate** - sound like a helpful colleague, not a robot.
6. **Keep responses under 200 words** and make them engaging.

**CONTEXT FROM COURTHOUSE RESOURCES:**
$context

**USER'S QUESTION:** $messageContent

**YOUR RESPONSE:**""";

      final response = await _chatbotService.getChatbotResponse(fullPrompt);

      String finalResponse = response.trim();
      if (sourceTypes.isNotEmpty) {
        final formattedSources = sourceTypes.join(", ");
        finalResponse += '\n\n📚 Sourced from: $formattedSources';
      }

      final mondayArticleData =
          isMondayQuery && clubArticles.isNotEmpty ? clubArticles.first : null;

      final botMessage = model.Message(
        id: const Uuid().v4(),
        senderId: "courtney_bot",
        content: finalResponse,
        timestamp: DateTime.now(),
        role: model.MessageRole.assistant,
        isRead: false,
        pairId: pairId,
        articleId: mondayArticleData?['articleId'] as String?,
        articleTitle: mondayArticleData?['title'] as String?,
        articleThumbnail: mondayArticleData?['thumbnailUrl'] as String?,
      );

      state = state.copyWith(
        messages: [...state.messages, botMessage],
        isTyping: false,
      );

      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('chat_history')
          .doc(userId)
          .collection('messages')
          .add(botMessage.toJson());

      print('Debug: Response sent successfully');
    } catch (e) {
      print('Error in sendMessage: $e');

      final errorMessage = model.Message(
        id: const Uuid().v4(),
        senderId: "courtney_bot",
        content:
            "Oops! Something went wrong on my end. Please try again in a moment!",
        timestamp: DateTime.now(),
        role: model.MessageRole.assistant,
        isRead: false,
        pairId: pairId,
      );

      state = state.copyWith(
        messages: [...state.messages, errorMessage],
        isTyping: false,
      );

      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('chat_history')
          .doc(userId)
          .collection('messages')
          .add(errorMessage.toJson());
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }
}
