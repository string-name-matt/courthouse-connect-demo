import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PossibleKnowledgebaseAdditionsScreen extends StatelessWidget {
  const PossibleKnowledgebaseAdditionsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('chat_history')
        .where('messages', isGreaterThan: []).snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Possible Knowledgebase Additions'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          final possibleAdditions = <Map<String, dynamic>>[];

          for (var doc in docs) {
            final messages = doc['messages'] as List<dynamic>? ?? [];
            for (int i = 0; i < messages.length; i++) {
              final msg = messages[i];
              final isAssistant = msg['senderId'] == 'courtney_bot';
              final alreadyFlagged = msg['isPossibleAddition'] == true;

              if (isAssistant && !alreadyFlagged) {
                final previous = i > 0 ? messages[i - 1] : null;
                possibleAdditions.add({
                  'userId': doc.id,
                  'assistantMessage': msg,
                  'userPrompt': previous?['senderId'] == 'user_id'
                      ? previous['content']
                      : 'Unknown',
                  'docRef': doc.reference,
                  'index': i,
                });
              }
            }
          }

          if (possibleAdditions.isEmpty) {
            return const Center(child: Text('No suggestions to review.'));
          }

          return ListView.builder(
            itemCount: possibleAdditions.length,
            itemBuilder: (context, index) {
              final entry = possibleAdditions[index];
              final userId = entry['userId'];
              final prompt = entry['userPrompt'];
              final response = entry['assistantMessage']['content'] ?? '';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('User: $userId',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 6),
                      const Text('Prompt:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(prompt),
                      const SizedBox(height: 12),
                      const Text('Courtney’s Response:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(response),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.add_box_outlined),
                          label: const Text('Mark as Possible Addition'),
                          onPressed: () async {
                            final docRef = entry['docRef'];
                            final fullList = List<Map<String, dynamic>>.from(
                                (await docRef.get())['messages'] ?? []);
                            fullList[entry['index']]['isPossibleAddition'] =
                                true;

                            await docRef.update({'messages': fullList});

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Marked for review.')),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
