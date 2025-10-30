import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:http/http.dart' as http;
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

class AiHelpArticleFormatterService {
  static final _apiKey = dotenv.env['OPENAI_API_KEY'];

  static Future<quill.Document?> enhanceDocument({
    required quill.Document originalDoc,
    required EnhancementMode mode,
  }) async {
    // Convert original Delta to HTML
    final deltaJson = originalDoc.toDelta().toJson();
    final html = QuillDeltaToHtmlConverter(deltaJson).convert();

    final prompt = _buildPrompt(mode, html);

    final response = await http.post(
      Uri.parse('https://api.openai.com/v1/chat/completions'),
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'gpt-4',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a professional help article assistant trained to write clear, polished support content for an internal team app. You are working with HTML generated from a rich text editor, so preserve formatting like lists, bold, and links.'
          },
          {
            'role': 'user',
            'content': prompt,
          }
        ],
        'temperature': 0.3,
        'max_tokens': 1200,
      }),
    );

    if (response.statusCode != 200) {
      print("❌ OpenAI Error: ${response.statusCode} - ${response.body}");
      return null;
    }

    final json = jsonDecode(response.body);
    final output = json['choices'][0]['message']['content'] as String?;

    if (output == null || output.trim().isEmpty) return null;

    // Convert enhanced HTML back to Delta
    final delta = HtmlToDelta().convert(output.trim());
    return quill.Document.fromDelta(delta);
  }

  static String _buildPrompt(EnhancementMode mode, String htmlInput) {
    switch (mode) {
      case EnhancementMode.spellcheck:
        return "Fix any spelling, grammar, or clarity issues in the following internal help article. The article is provided as HTML, so preserve all formatting such as lists, bold, and links. Do not change the tone or meaning.\n\n$htmlInput";

      case EnhancementMode.format:
        return "Reformat the following internal help article (HTML format) to follow professional structure: include a title if missing, a short description/introduction if helpful, and use consistent bullet points, spacing, and clarity. Keep all original formatting and return HTML only.\n\n$htmlInput";

      case EnhancementMode.summarize:
        return "Summarize the following help article into a clean HTML bullet list. Keep any important bolded headers if applicable. Input is in HTML format:\n\n$htmlInput";
    }
  }
}

enum EnhancementMode {
  spellcheck,
  format,
  summarize,
}
