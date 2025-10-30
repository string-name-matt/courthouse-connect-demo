import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../shared/widgets/show_stacked_article_dialog.dart';

Future<void> handleCourtneyArticleFlow(
  BuildContext context,
  Map<String, dynamic> request,
) async {
  final shouldContinue = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Generate with Courtney?"),
      content: const Text(
        "Would you like Courtney to automatically generate the article title and description based on this maintenance request?",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text("Yes, Generate",
              style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );

  if (shouldContinue != true) return;

  final club = request['responses']?['0'] ?? '';
  final room = request['responses']?['2'] ?? '';
  final issue = request['responses']?['1'] ?? '';
  final apiKey = dotenv.get('OPENAI_API_KEY');

  showCourtneyLoadingDialog(context);

  await Future.delayed(const Duration(milliseconds: 100));

  try {
    final response = await Dio().post(
      'https://api.openai.com/v1/chat/completions',
      options: Options(headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      }),
      data: {
        'model': 'gpt-3.5-turbo',
        'temperature': 0.7,
        'max_tokens': 200,
        'messages': [
          {
            'role': 'system',
            'content': '''
You are Courtney, a helpful assistant acting as a **Club Director** writing internal updates for employees at a health club.

Your job is to generate:
- A clear, casual **article title** (no quotes or unnecessary punctuation)
- A short, informative **description** (length based on issue description length) that sounds like a Club Director notifying staff about a facility update or maintenance issue

Instructions:
- Do **not** include quotation marks around the title or description
- Avoid overly formal language — write like a director posting to an employee bulletin board
- Focus only on internal communication (do **not** mention members or thank readers)
- Skip fluff like "We're working hard" or "Thank you for your patience"
- Never mention "Courthouse" or "Health Club" — employees already know the location

Respond only in this format:
Title: [Generated Title]  
Description: [Generated Description]
'''
          },
          {
            'role': 'user',
            'content': '''
Club: $club
Room: $room
Issue: $issue

Format:
Title: [Generated Title]
Description: [Generated Description]
'''
          },
        ],
      },
    ).timeout(const Duration(seconds: 20));

    Navigator.of(context).pop(); // close loading

    final text = response.data['choices'][0]['message']['content'] as String;
    final lines = text.trim().split('\n');

    final title = lines
        .firstWhere((l) => l.toLowerCase().startsWith('title:'),
            orElse: () => 'Title: Maintenance Update')
        .replaceFirst(RegExp(r'Title:\s*', caseSensitive: false), '')
        .trim();

    final description = lines
        .firstWhere((l) => l.toLowerCase().startsWith('description:'),
            orElse: () => 'Description: Maintenance update.')
        .replaceFirst(RegExp(r'Description:\s*', caseSensitive: false), '')
        .trim();

    showStackedArticleDialog(
      context: context,
      request: request,
      prefillTitle: title,
      prefillDescription: description,
      selectedClub: club,
      shouldGenerateImage: false,
    );
  } catch (e) {
    Navigator.of(context).pop(); // close loading
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Oops!"),
        content: Text("⚠️ Failed to generate article: $e"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }
}

Future<void> showCourtneyLoadingDialog(BuildContext context) async {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(strokeWidth: 3),
            const SizedBox(width: 20),
            Flexible(
              child: Text(
                'Courtney is writing your article...',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey[800],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
