import 'package:flutter/material.dart';

import '../models/class_model.dart';

/// A dialog widget to display class details and handle certification requests.
class ClassDetailsDialog extends StatelessWidget {
  final ClassModel classData;
  final String userEmail;

  const ClassDetailsDialog({
    Key? key,
    required this.classData,
    required this.userEmail,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final instructors = (classData.instructors as List).cast<String>();

    return AlertDialog(
      title: Text(classData.name ?? "Class Details"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Description: ${classData.description ?? 'No description'}"),
          Text("Locations: ${classData.locations?.join(", ") ?? 'Unknown'}"),
          const SizedBox(height: 8),
          // Show a "Request Certification" button only if
          // user is NOT already in the instructors list
          if (!instructors.contains(userEmail)) ...[
            const Divider(),
            ElevatedButton.icon(
              icon: const Icon(Icons.school),
              label: const Text('Request Certification'),
              onPressed: () async {
                Navigator.pop(context); // Close the dialog
                // For instance, call a helper method or provider
                // await _requestCertification(classData.id, userEmail);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Certification request submitted!"),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Close"),
        ),
      ],
    );
  }

// Future<void> _requestCertification(String classId, String email) async {
//   // Store the certification request in Firestore
//   await FirebaseFirestore.instance
//       .collection('businesses')
//       .doc('courthouse_club_fitness')
//       .collection('certificationRequests')
//       .add({
//     'classId': classId,
//     'className': classData.name,
//     'email': email,
//     'timestamp': FieldValue.serverTimestamp(),
//     'status': 'pending'
//   });
//
//   // Send a notification to the manager
//   await sendNotification(
//     recipientId: 'stringnamematt@gmail.com',
//     message: 'Certification request for ${classData.name} from $email',
//     type: 'certification_request',
//   );
// }
}
