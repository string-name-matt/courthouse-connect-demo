import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

class CourtneyTranscriptReviewScreen extends StatelessWidget {
  const CourtneyTranscriptReviewScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final chatHistoryRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('chat_history');

    return Scaffold(
      appBar: AppBar(title: const Text('Courtney Transcript Review')),
      body: FutureBuilder<QuerySnapshot>(
        future: chatHistoryRef.get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final userDocs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: userDocs.length,
            itemBuilder: (context, index) {
              final userDoc = userDocs[index];
              final userId = userDoc.id;

              return FutureBuilder<QuerySnapshot>(
                future: chatHistoryRef
                    .doc(userId)
                    .collection('messages')
                    .orderBy('timestamp', descending: true)
                    .limit(1)
                    .get(),
                builder: (context, msgSnapshot) {
                  final message = msgSnapshot.data?.docs.firstOrNull;

                  final timestamp =
                      (message?['timestamp'] as Timestamp?)?.toDate();

                  return ListTile(
                    title: Text(userId),
                    subtitle: Text(
                      timestamp != null
                          ? 'Last updated: ${timestamp.toLocal().toString().split('.').first}'
                          : 'No messages',
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () async {
                      final fullMessages = await chatHistoryRef
                          .doc(userId)
                          .collection('messages')
                          .orderBy('timestamp')
                          .get();

                      final messageList =
                          fullMessages.docs.map((doc) => doc.data()).toList();

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TranscriptDetailScreen(
                            userId: userId,
                            messages: messageList,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class TranscriptDetailScreen extends StatelessWidget {
  final String userId;
  final List<dynamic> messages;

  const TranscriptDetailScreen({
    Key? key,
    required this.userId,
    required this.messages,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final reversed = messages.reversed.toList();

    return Scaffold(
      appBar: AppBar(title: Text('Transcript for $userId')),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: reversed.length,
        itemBuilder: (context, index) {
          final msg = reversed[index];
          final isUser = msg['senderId'] == 'user_id';
          final timestamp = (msg['timestamp'] as Timestamp?)?.toDate();
          final time = timestamp != null
              ? '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}'
              : 'Unknown';

          return Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isUser ? Colors.blue[100] : Colors.grey[200],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment:
                    isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    msg['content'] ?? '',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
