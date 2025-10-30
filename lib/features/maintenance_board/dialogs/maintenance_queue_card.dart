import 'package:cached_network_image/cached_network_image.dart';
import 'package:ch_connect/features/maintenance_board/dialogs/maintenance_card_dialog.dart';
import 'package:ch_connect/features/maintenance_board/dialogs/post_as_article_menu.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../../shared/side_tooltip.dart';
import '../../../utils/date_utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../helpers/send_to_board_with_courtney.dart';
import '../models/maintenance_request_model.dart';
import 'confirm_archive_dialog.dart';

class MaintenanceQueueCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> request;
  final int index;

  const MaintenanceQueueCard({
    super.key,
    required this.request,
    required this.index,
  });

  @override
  ConsumerState<MaintenanceQueueCard> createState() =>
      _MaintenanceQueueCardState();
}

class _MaintenanceQueueCardState extends ConsumerState<MaintenanceQueueCard>
    with SingleTickerProviderStateMixin {
  late Future<QuerySnapshot> maintenanceRequestQuery;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  Future<QuerySnapshot> fetchMaintenanceRequest() {
    final formSubmissionId = widget.request['id'];

    return FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('boards')
        .doc('maintenance')
        .collection('requests')
        .where('reportedBy.formSubmissionId', isEqualTo: formSubmissionId)
        .limit(1)
        .get();
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    Future.delayed(Duration(milliseconds: widget.index * 100), () {
      if (mounted) {
        _controller.forward();
      }
    });

    maintenanceRequestQuery = fetchMaintenanceRequest();
  }

  void refreshCard() {
    setState(() {
      maintenanceRequestQuery = fetchMaintenanceRequest();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userDataProvider).asData?.value;
    final responses = widget.request['responses'] ?? {};
    final club = responses['0'] ?? 'Unknown Club';
    final message = responses['1'] ?? 'No message';
    final room = responses['2'] ?? 'Unknown Room';
    final docId = widget.request['id'];
    final timestamp = widget.request['submittedAt'] as Timestamp?;
    final submittedBy =
        '${widget.request['submittedBy']?['firstName'] ?? 'Unknown'} ${widget.request['submittedBy']?['lastName'] ?? ''}'
            .trim();

    final rawImage = responses['3'];
    final String? imageUrl = (() {
      if (rawImage is List && rawImage.isNotEmpty) {
        final first = rawImage.first.toString();
        return first.startsWith('http') ? first : null;
      } else if (rawImage is String && rawImage.startsWith('http')) {
        return rawImage;
      }
      return null;
    })();

    return FutureBuilder<QuerySnapshot>(
      future: maintenanceRequestQuery,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildShimmerCard();
        }

        final docs = snapshot.data!.docs;
        final bool isEscalated = docs.isNotEmpty;
        final escalatedData =
            isEscalated ? docs.first.data() as Map<String, dynamic> : null;

        return FadeTransition(
            opacity: _fadeAnimation,
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              child: InkWell(
                onTap: () {
                  if (isEscalated) {
                    final maintenanceRequestId = docs.first.id;
                    final maintenanceRequestData =
                        docs.first.data() as Map<String, dynamic>;

                    final maintenanceRequest = MaintenanceRequest.fromMap(
                      maintenanceRequestId,
                      maintenanceRequestData,
                    );

                    showDialog(
                      context: context,
                      builder: (_) => MaintenanceCardDialog(
                        request: maintenanceRequest,
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Club: $club',
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600)),
                          IconButton(
                            icon: const Icon(Icons.archive_outlined,
                                color: Colors.blueGrey),
                            tooltip: 'Archive request',
                            onPressed: () => showConfirmArchiveDialog(
                              context: context,
                              docId: docId,
                              request: widget.request,
                              ref: ref,
                              userEmail: user?.email ?? 'unknown',
                              isAdmin: user?.isAdmin ?? false,
                              club: user?.club,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Room: $room', style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 4),
                      Text('Issue: $message',
                          style: const TextStyle(fontSize: 14)),
                      if (imageUrl != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('Image: ',
                                style: TextStyle(fontSize: 14)),
                            GestureDetector(
                              onTap: () => _showImageDialog(context, imageUrl),
                              child: const Text(
                                'View Image',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.blueAccent,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                          'Submitted by $submittedBy on ${formatTimestamp(timestamp)}'),

                      if (isEscalated && escalatedData != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Chip(
                              backgroundColor: Colors.blueGrey.shade100,
                              label: Text(
                                '${_boardLabel(escalatedData['boardType'])} • ${_statusLabel(escalatedData['status'])}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PostAsArticleMenu(request: widget.request),
                          const SizedBox(width: 8),
                          if (!isEscalated && (user?.isAdmin ?? false))
                            _BoardEscalationMenu(
                              request: widget.request,
                              refreshParent: refreshCard,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ));
      },
    );
  }

  Widget _buildShimmerCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Club name and Archive button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 14,
                    width: 100,
                    color: Colors.white,
                  ),
                  Container(
                    height: 24,
                    width: 24,
                    color: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Room
              Container(
                height: 14,
                width: 150,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              // Issue
              Container(
                height: 14,
                width: 200,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              // Submitted by
              Container(
                height: 14,
                width: 120,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: InteractiveViewer(
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              placeholder: (context, url) => const SizedBox(
                width: 300,
                height: 300,
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => const SizedBox(
                width: 300,
                height: 300,
                child: Center(child: Icon(Icons.broken_image)),
              ),
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }

  String _boardLabel(String? type) {
    switch (type) {
      case 'pool':
        return 'Pool Board';
      case 'it':
        return 'IT Board';
      default:
        return 'Maintenance Board';
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'in_progress':
        return 'In Progress';
      case 'complete':
        return 'Completed';
      default:
        return 'New';
    }
  }
}

class _BoardEscalationMenu extends ConsumerWidget {
  final Map<String, dynamic> request;
  final VoidCallback refreshParent;

  const _BoardEscalationMenu({
    required this.request,
    required this.refreshParent,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Escalate to Maintenance',
      icon: const Icon(Icons.build_circle_outlined,
          size: 30, color: Colors.blueGrey),
      onSelected: (value) async {
        if (value == 'general' || value == 'pool' || value == 'it') {
          final user = ref.read(userDataProvider).asData?.value;
          if (user == null) return;

          final responses = request['responses'] ?? {};
          final selectedClub = responses['0'] ?? 'Unknown';
          final room = responses['1'] ?? '';
          final issue = responses['2'] ?? '';
          final userNote = responses['3'];
          final rawImage = responses['4'];

          final imageUrl = (() {
            if (rawImage is List && rawImage.isNotEmpty) {
              final first = rawImage.first.toString();
              return first.startsWith('http') ? first : null;
            } else if (rawImage is String && rawImage.startsWith('http')) {
              return rawImage;
            }
            return null;
          })();

          final submittedBy = {
            'firstName': user.firstName,
            'lastName': user.lastName,
            'email': user.email,
            'uid': user.id,
            'jobTitle': user.jobTitle,
          };

          final reportedBy = request['submittedBy'] ?? submittedBy;

          final docId = request['id'];

          // Show loading spinner while escalating
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          );

          await sendToBoardWithCourtney(
            club: selectedClub,
            room: room,
            issue: issue,
            requestDocId: docId,
            userNote: userNote,
            imageUrl: imageUrl ?? '',
            tags: [],
            submittedBy: submittedBy,
            reportedBy: reportedBy,
            boardType: value,
          );

          if (context.mounted) {
            Navigator.of(context).pop(); // close loading spinner

            await showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) {
                // Auto close after 2 seconds
                Future.delayed(const Duration(seconds: 2), () {
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                });

                return Dialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  child: const Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 64, color: Colors.green),
                        SizedBox(height: 16),
                        Text(
                          'Sent to Maintenance Board successfully!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.blueGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );

            refreshParent(); // 🆕 Refresh the parent Future
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Coming soon: Send to $value board')),
          );
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'general',
          child: SideTooltip(
            message: 'Send to Maintenance Board',
            child: Row(
              children: [
                Icon(Icons.construction_outlined, color: Colors.blueGrey),
                SizedBox(width: 10),
                Text('Maintenance Board'),
              ],
            ),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'pool',
          child: SideTooltip(
            message: 'Send to Pool Maintenance Board',
            child: Row(
              children: [
                Icon(Icons.pool_outlined, color: Colors.teal),
                SizedBox(width: 10),
                Text('Pool Maintenance'),
              ],
            ),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'it',
          child: SideTooltip(
            message: 'Send to IT Board',
            child: Row(
              children: [
                Icon(Icons.computer_outlined, color: Colors.deepPurple),
                SizedBox(width: 10),
                Text('IT Issue'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
