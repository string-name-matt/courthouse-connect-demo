import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';

class FeedbackManagementScreen extends ConsumerStatefulWidget {
  const FeedbackManagementScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<FeedbackManagementScreen> createState() => _FeedbackManagementScreenState();
}

class _FeedbackManagementScreenState extends ConsumerState<FeedbackManagementScreen> {
  String _selectedFilter = 'All';
  final List<String> _filterOptions = ['All', 'Bug', 'Feedback', 'Feature Request', 'Other', 'Resolved'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _buildFeedbackList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.feedback, color: Colors.blueGrey[700], size: 32),
          const SizedBox(width: 16),
          const Text(
            'Employee Feedback Management',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF37474F),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<String>(
              value: _selectedFilter,
              underline: const SizedBox(),
              items: _filterOptions.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedFilter = newValue;
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getFeedbackStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print('Firestore query error: ${snapshot.error}');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 8),
                const Text(
                  'Check console for clickable index creation link',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.feedback_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No feedback found',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        final feedbackDocs = snapshot.data!.docs;
        
        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: feedbackDocs.length,
          itemBuilder: (context, index) {
            final doc = feedbackDocs[index];
            final data = doc.data() as Map<String, dynamic>;
            
            return _buildFeedbackCard(doc.id, data);
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getFeedbackStream() {
    Query query = FirebaseFirestore.instance
        .collection('businesses/courthouse_club_fitness/feedback')
        .orderBy('timestamp', descending: true);

    if (_selectedFilter == 'Resolved') {
      query = query.where('resolved', isEqualTo: true);
    } else if (_selectedFilter != 'All') {
      query = query.where('type', isEqualTo: _selectedFilter);
    }

    return query.snapshots();
  }

  Widget _buildFeedbackCard(String docId, Map<String, dynamic> data) {
    final type = data['type'] ?? 'Unknown';
    final description = data['description'] ?? '';
    final user = data['user'] ?? 'Anonymous';
    final timestamp = data['timestamp'] as Timestamp?;
    final attachments = List<String>.from(data['attachments'] ?? []);
    final isResolved = data['resolved'] == true;
    final resolvedAt = data['resolvedAt'] as Timestamp?;
    
    final formattedDate = timestamp != null 
        ? DateFormat('MMM dd, yyyy - HH:mm').format(timestamp.toDate())
        : 'Unknown date';
    
    final resolvedDate = resolvedAt != null 
        ? DateFormat('MMM dd, yyyy - HH:mm').format(resolvedAt.toDate())
        : null;

    Color typeColor = _getTypeColor(type);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: typeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: typeColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    type,
                    style: TextStyle(
                      color: typeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (isResolved)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Resolved',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                PopupMenuButton<String>(
                  onSelected: (value) => _handleAction(docId, value, data),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'copy',
                      child: Row(
                        children: [
                          Icon(Icons.copy, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Copy Feedback'),
                        ],
                      ),
                    ),
                    if (!(data['resolved'] == true))
                      const PopupMenuItem(
                        value: 'resolve',
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            SizedBox(width: 8),
                            Text('Mark as Resolved'),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
            if (attachments.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Attachments:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: attachments.length,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => _showImageDialog(attachments[index]),
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: attachments[index],
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              errorWidget: (context, url, error) => const Icon(
                                Icons.error,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.person, color: Colors.blueGrey[600], size: 16),
                const SizedBox(width: 4),
                Text(
                  user,
                  style: TextStyle(
                    color: Colors.blueGrey[600],
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.access_time, color: Colors.blueGrey[600], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            color: Colors.blueGrey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    if (isResolved && resolvedDate != null)
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green[600], size: 16),
                          const SizedBox(width: 4),
                          Text(
                            'Resolved: $resolvedDate',
                            style: TextStyle(
                              color: Colors.green[600],
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Bug':
        return Colors.red;
      case 'Feature Request':
        return Colors.blue;
      case 'Feedback':
        return Colors.green;
      case 'Other':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: const Text('Attachment'),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  errorWidget: (context, url, error) => const Center(
                    child: Icon(Icons.error, size: 64, color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleAction(String docId, String action, Map<String, dynamic> data) async {
    switch (action) {
      case 'copy':
        await _copyFeedback(data);
        break;
      case 'resolve':
        await _resolveFeedback(docId);
        break;
      case 'delete':
        await _deleteFeedback(docId);
        break;
    }
  }

  Future<void> _copyFeedback(Map<String, dynamic> data) async {
    final type = data['type'] ?? 'Unknown';
    final description = data['description'] ?? '';
    final user = data['user'] ?? 'Anonymous';
    final timestamp = data['timestamp'] as Timestamp?;
    final attachments = List<String>.from(data['attachments'] ?? []);
    
    final formattedDate = timestamp != null 
        ? DateFormat('MMM dd, yyyy - HH:mm').format(timestamp.toDate())
        : 'Unknown date';

    final feedbackText = '''
Feedback Type: $type
Submitted by: $user
Date: $formattedDate

Description:
$description

${attachments.isNotEmpty ? 'Attachments: ${attachments.length} image(s)' : 'No attachments'}
''';

    await Clipboard.setData(ClipboardData(text: feedbackText));
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feedback copied to clipboard'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  Future<void> _resolveFeedback(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses/courthouse_club_fitness/feedback')
          .doc(docId)
          .update({'resolved': true, 'resolvedAt': FieldValue.serverTimestamp()});
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Feedback marked as resolved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error resolving feedback: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteFeedback(String docId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Feedback'),
        content: const Text('Are you sure you want to delete this feedback? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('businesses/courthouse_club_fitness/feedback')
            .doc(docId)
            .delete();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Feedback deleted'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting feedback: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}