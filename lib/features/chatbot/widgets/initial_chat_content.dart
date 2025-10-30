import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InitialChatContent extends ConsumerWidget {
  const InitialChatContent({
    Key? key,
    required this.shuffledSuggestions,
    required this.onSendSuggestion,
  }) : super(key: key);

  final List<String> shuffledSuggestions;
  final Function(String) onSendSuggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 32.0),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 32,
            backgroundImage: AssetImage('assets/images/courtney_profile.png'),
          ),
          const SizedBox(height: 12),
          const Text(
            "Hi, I'm Courtney!",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Text(
            "Ask me anything about working at Courthouse. \nI'm still in progress, but I'm here to help!",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shuffledSuggestions
                .take(6)
                .map((s) => ActionChip(
                      label: Text(s),
                      onPressed: () => onSendSuggestion(s),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}
