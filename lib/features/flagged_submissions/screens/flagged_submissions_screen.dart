import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Import for Clipboard functionality
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FlaggedSubmissionsScreen extends ConsumerWidget {
  const FlaggedSubmissionsScreen({Key? key}) : super(key: key);

  void _approveFlaggedMessage(BuildContext context, String messageId) async {
    try {
      // Reference the flagged message
      DocumentSnapshot flaggedMessageDoc = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('flagged_messages')
          .doc(messageId)
          .get();

      if (flaggedMessageDoc.exists) {
        // Get the flagged data
        final data = flaggedMessageDoc.data() as Map<String, dynamic>;

        // Save it to the approved interactions collection
        await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('approved_interactions')
            .add({
          'userPrompt': data['userPrompt'],
          'response': data['response'],
          'comment': data['comment'],
          'approvedTimestamp': DateTime.now(),
        });

        // Delete the original flagged message after approval
        await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('flagged_messages')
            .doc(messageId)
            .delete();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Message $messageId approved and moved to approved interactions!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message not found!')),
        );
      }
    } catch (e) {
      print("Error approving message: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error approving message: $e')),
      );
    }
  }

  void _denyFlaggedMessage(BuildContext context, String messageId) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('flagged_messages')
          .doc(messageId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message $messageId denied and deleted.')),
      );
    } catch (e) {
      print("Error deleting message: $e");
    }
  }

  Widget _buildFlaggedMessageCard(
      BuildContext context, Map<String, dynamic> data, String messageId) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Flagged Interaction',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            // User Prompt
            Text(
              'User Prompt: ${data['userPrompt'] != 'N/A' ? data['userPrompt'] : 'Unknown Prompt'}',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            // Assistant's Response
            Text(
              "Courtney's Response: ${data['response'] != 'N/A' ? data['response'] : 'No Response'}",
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            // User Comment
            Text(
              'User Comment: ${data['comment'] ?? 'No Comments'}',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.check_circle, color: Colors.green),
                  label: const Text('Approve'),
                  onPressed: () => _approveFlaggedMessage(context, messageId),
                ),
                const SizedBox(width: 16),
                TextButton.icon(
                  icon: const Icon(Icons.cancel, color: Colors.red),
                  label: const Text('Deny'),
                  onPressed: () => _denyFlaggedMessage(context, messageId),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Set a maximum width for the content on larger screens
    const double maxContentWidth = 800.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flagged Submissions'),
        backgroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: _buildDrawer(context),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('businesses')
                .doc('courthouse_club_fitness')
                .collection('flagged_messages')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No flagged submissions to review.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                );
              }

              final flaggedMessages = snapshot.data!.docs;

              return ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                itemCount: flaggedMessages.length,
                itemBuilder: (context, index) {
                  final messageDoc = flaggedMessages[index];
                  final data = messageDoc.data() as Map<String, dynamic>;

                  return _buildFlaggedMessageCard(context, data, messageDoc.id);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.blueGrey.shade700,
            ),
            child: const Text(
              'Menu',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.flag),
            title: const Text('Flagged Submissions'),
            onTap: () {
              Navigator.pop(context);
              // Already on flagged submissions screen
            },
          ),
          ListTile(
            leading: const Icon(Icons.check),
            title: const Text('Approved Submissions'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const ApprovedSubmissionsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ApprovedSubmissionsScreen extends ConsumerWidget {
  const ApprovedSubmissionsScreen({Key? key}) : super(key: key);

  void _exportApprovedInteractions(BuildContext context) async {
    try {
      QuerySnapshot approvedDocs = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('approved_interactions')
          .get();

      if (approvedDocs.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No approved interactions to export.')),
        );
        return;
      }

      StringBuffer csvBuffer = StringBuffer();
      csvBuffer.writeln(
          'User Prompt, Courtney\'s Response, User Comment, Approved Timestamp');

      for (var doc in approvedDocs.docs) {
        final data = doc.data() as Map<String, dynamic>;
        csvBuffer.writeln(
          '${data['userPrompt']}, ${data['response']}, ${data['comment'] ?? 'No Comments'}, ${data['approvedTimestamp']}',
        );
      }

      // Copy CSV to clipboard
      Clipboard.setData(ClipboardData(text: csvBuffer.toString()));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Approved interactions exported to clipboard.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting interactions: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Set a maximum width for the content on larger screens
    const double maxContentWidth = 800.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Approved Submissions'),
        backgroundColor: Colors.blueGrey.shade700,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Approved Submissions',
            onPressed: () => _exportApprovedInteractions(context),
          )
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('businesses')
                .doc('courthouse_club_fitness')
                .collection('approved_interactions')
                .orderBy('approvedTimestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No approved submissions to review.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                );
              }

              final approvedMessages = snapshot.data!.docs;

              return ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                itemCount: approvedMessages.length,
                itemBuilder: (context, index) {
                  final data =
                      approvedMessages[index].data() as Map<String, dynamic>;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Approved Interaction',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'User Prompt: ${data['userPrompt'] ?? 'Unknown Prompt'}',
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Courtney's Response: ${data['response'] ?? 'No Response'}",
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'User Comment: ${data['comment'] ?? 'No Comments'}',
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Approved Timestamp: ${data['approvedTimestamp'] ?? 'Unknown'}',
                            style: const TextStyle(
                                fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
