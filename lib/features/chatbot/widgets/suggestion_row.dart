import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Keep if using ref.read inside, otherwise remove

import '../../../providers/app_user_provider.dart'; // Assuming ref.read(appUserProvider) is used
import '../providers/chatbot_notifier.dart'; // Assuming sendMessage is here

class SuggestionRow extends ConsumerWidget {
  const SuggestionRow({
    Key? key,
    required this.shuffledSuggestions,
    required this.onShuffleSuggestions,
    required this.onHideSuggestions,
    required this.chatNotifier,
  }) : super(key: key);

  final List<String> shuffledSuggestions;
  final VoidCallback onShuffleSuggestions;
  final VoidCallback onHideSuggestions;
  final ChatbotNotifier chatNotifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      color: Colors.grey[100],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, color: Colors.amber),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Try asking:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.casino),
                tooltip: 'Shuffle suggestions',
                onPressed: onShuffleSuggestions,
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Hide suggestions',
                onPressed: onHideSuggestions,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shuffledSuggestions
                .take(4)
                .map((s) => ActionChip(
                      label: Text(s),
                      onPressed: () => chatNotifier.sendMessage(
                          s, ref.read(appUserProvider)),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}
