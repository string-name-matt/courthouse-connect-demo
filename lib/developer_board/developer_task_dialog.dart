import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/user_by_id_provider.dart';
import 'developer_board_provider.dart';
import 'developer_task_model.dart';

class DeveloperTaskDialog extends ConsumerStatefulWidget {
  final DeveloperTask task;

  const DeveloperTaskDialog({super.key, required this.task});

  @override
  ConsumerState<DeveloperTaskDialog> createState() =>
      _DeveloperTaskDialogState();
}

class _DeveloperTaskDialogState extends ConsumerState<DeveloperTaskDialog> {
  late String _status;
  bool _updatingStatus = false;
  bool _addingComment = false;
  final TextEditingController _commentController = TextEditingController();

  final List<String> _statusOptions = const [
    'backlog',
    'in_progress',
    'review',
    'qa',
    'blocked',
    'done',
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.task.status;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String newStatus) async {
    if (newStatus == _status) return;

    setState(() => _updatingStatus = true);
    try {
      final service = ref.read(developerBoardServiceProvider);
      await service.updateStatus(taskId: widget.task.id, status: newStatus);
      if (mounted) {
        setState(() {
          _status = newStatus;
          _updatingStatus = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status updated successfully')), 
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _updatingStatus = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e')),
        );
      }
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _addingComment = true);
    try {
      final service = ref.read(developerBoardServiceProvider);
      final comment = DeveloperComment(
        id: '',
        taskId: widget.task.id,
        userId: userId,
        text: text,
        createdAt: DateTime.now(),
      );
      await service.addComment(comment);
      if (mounted) {
        _commentController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post comment: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _addingComment = false);
      }
    }
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open link')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final commentsAsync = ref.watch(developerTaskCommentsProvider(widget.task.id));
    final creatorAsync = ref.watch(userByIdProvider(widget.task.createdBy));

    String creatorName = 'Unknown teammate';
    creatorAsync.whenData((user) {
      if (user != null) {
        creatorName = user.fullName;
      }
    });

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                color: Colors.blueGrey.shade50,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.task.title,
                          style: GoogleFonts.roboto(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Badge(
                              label: _formatStatus(_status),
                              color: _statusColor(_status),
                              icon: Icons.dashboard_customize,
                            ),
                            _Badge(
                              label: _formatPriority(widget.task.priority),
                              color: _priorityColor(widget.task.priority),
                              icon: Icons.flag,
                            ),
                            if (widget.task.dueDate != null)
                              _Badge(
                                label:
                                    'Due ${DateFormat('MMM d').format(widget.task.dueDate!)}',
                                color: _dueDateColor(widget.task.dueDate!),
                                icon: Icons.calendar_today,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  )
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Summary',
                              style: GoogleFonts.roboto(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Colors.blueGrey.shade700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                    color: Colors.black.withOpacity(0.04),
                                  ),
                                ],
                              ),
                              child: Text(
                                widget.task.description.isNotEmpty
                                    ? widget.task.description
                                    : 'No description provided.',
                                style: GoogleFonts.roboto(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: Colors.blueGrey.shade800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _InfoRow(
                              icon: Icons.person,
                              label: 'Created by',
                              value: creatorName,
                            ),
                            _InfoRow(
                              icon: Icons.access_time,
                              label: 'Created',
                              value: DateFormat('MMM d, yyyy • h:mm a')
                                  .format(widget.task.createdAt),
                            ),
                            _InfoRow(
                              icon: Icons.update,
                              label: 'Last updated',
                              value: DateFormat('MMM d, yyyy • h:mm a')
                                  .format(widget.task.updatedAt),
                            ),
                            if (widget.task.assignees.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                'Assignees',
                                style: GoogleFonts.roboto(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: Colors.blueGrey.shade700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: widget.task.assignees
                                    .map(
                                      (assignee) => Chip(
                                        backgroundColor: Colors.blueGrey.shade50,
                                        label: Text(assignee),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            if (widget.task.watchers.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              Text(
                                'Watchers',
                                style: GoogleFonts.roboto(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: Colors.blueGrey.shade700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: widget.task.watchers
                                    .map(
                                      (watcher) => Chip(
                                        backgroundColor: Colors.blueGrey.shade50,
                                        label: Text(watcher),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            if (widget.task.tags.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              Text(
                                'Tags',
                                style: GoogleFonts.roboto(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: Colors.blueGrey.shade700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: widget.task.tags
                                    .map(
                                      (tag) => Chip(
                                        backgroundColor: Colors.blueGrey.shade50,
                                        label: Text(tag),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            if (widget.task.githubUrl != null ||
                                widget.task.designUrl != null ||
                                widget.task.relatedTicket != null) ...[
                              const SizedBox(height: 24),
                              Text(
                                'Resources',
                                style: GoogleFonts.roboto(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: Colors.blueGrey.shade700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (widget.task.githubUrl != null)
                                    _ResourceLink(
                                      icon: Icons.code,
                                      label: 'Repository',
                                      url: widget.task.githubUrl!,
                                      onTap: _openLink,
                                    ),
                                  if (widget.task.designUrl != null)
                                    _ResourceLink(
                                      icon: Icons.design_services,
                                      label: 'Design reference',
                                      url: widget.task.designUrl!,
                                      onTap: _openLink,
                                    ),
                                  if (widget.task.relatedTicket != null)
                                    _ResourceLink(
                                      icon: Icons.link,
                                      label: 'Related ticket',
                                      url: widget.task.relatedTicket!,
                                      onTap: _openLink,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 320,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                  color: Colors.black.withOpacity(0.05),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Update status',
                                  style: GoogleFonts.roboto(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: Colors.blueGrey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _statusOptions
                                      .map((status) => ChoiceChip(
                                            label: Text(_formatStatus(status)),
                                            selected: _status == status,
                                            onSelected: _updatingStatus
                                                ? null
                                                : (selected) {
                                                    if (selected) {
                                                      _updateStatus(status);
                                                    }
                                                  },
                                          ))
                                      .toList(),
                                ),
                                if (_updatingStatus) ...[
                                  const SizedBox(height: 12),
                                  const LinearProgressIndicator(minHeight: 3),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                    color: Colors.black.withOpacity(0.05),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Activity & notes',
                                    style: GoogleFonts.roboto(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: Colors.blueGrey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Expanded(
                                    child: commentsAsync.when(
                                      data: (comments) {
                                        if (comments.isEmpty) {
                                          return const Center(
                                            child: Text(
                                              'No updates yet',
                                              style: TextStyle(color: Colors.grey),
                                            ),
                                          );
                                        }
                                        return ListView.separated(
                                          itemCount: comments.length,
                                          separatorBuilder: (_, __) =>
                                              const SizedBox(height: 12),
                                          itemBuilder: (context, index) {
                                            final comment = comments[index];
                                            final userAsync = ref.watch(
                                                userByIdProvider(comment.userId));
                                            String author = 'Team member';
                                            userAsync.whenData((user) {
                                              if (user != null) {
                                                author = user.fullName;
                                              }
                                            });
                                            return _CommentTile(
                                              author: author,
                                              timestamp: comment.createdAt,
                                              text: comment.text,
                                            );
                                          },
                                        );
                                      },
                                      loading: () =>
                                          const Center(child: CircularProgressIndicator()),
                                      error: (error, _) => Center(
                                        child: Text('Failed to load comments: $error'),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _commentController,
                                    minLines: 2,
                                    maxLines: 4,
                                    decoration: const InputDecoration(
                                      hintText: 'Share progress, blockers, or notes...',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton.icon(
                                      onPressed:
                                          _addingComment ? null : () => _addComment(),
                                      icon: _addingComment
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            )
                                          : const Icon(Icons.send),
                                      label: const Text('Post update'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blueGrey,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'backlog':
        return 'Backlog';
      case 'in_progress':
        return 'In Progress';
      case 'review':
        return 'Code Review';
      case 'qa':
        return 'QA Testing';
      case 'blocked':
        return 'Blocked';
      case 'done':
        return 'Done';
      default:
        return status;
    }
  }

  String _formatPriority(String priority) {
    switch (priority) {
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      case 'high':
        return 'High';
      case 'critical':
        return 'Critical';
      default:
        return priority;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'backlog':
        return Colors.blueGrey;
      case 'in_progress':
        return Colors.blue.shade600;
      case 'review':
        return Colors.orange.shade700;
      case 'qa':
        return Colors.teal.shade600;
      case 'blocked':
        return Colors.red.shade600;
      case 'done':
        return Colors.green.shade600;
      default:
        return Colors.blueGrey;
    }
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'low':
        return Colors.blueGrey.shade200;
      case 'medium':
        return Colors.blueGrey.shade400;
      case 'high':
        return Colors.deepOrangeAccent;
      case 'critical':
        return Colors.redAccent;
      default:
        return Colors.blueGrey;
    }
  }

  Color _dueDateColor(DateTime dueDate) {
    final now = DateTime.now();
    if (dueDate.isBefore(now)) {
      return Colors.redAccent;
    }
    if (dueDate.difference(now).inDays <= 3) {
      return Colors.deepOrangeAccent;
    }
    return Colors.blueGrey;
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blueGrey.shade400),
          const SizedBox(width: 8),
          Text(
            '$label:',
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Colors.blueGrey.shade600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.roboto(
                fontSize: 13,
                color: Colors.blueGrey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _Badge({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourceLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final String url;
  final ValueChanged<String> onTap;

  const _ResourceLink({
    required this.icon,
    required this.label,
    required this.url,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: () => onTap(url),
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            Icon(icon, color: Colors.blueGrey.shade400),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.blueGrey.shade700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    url,
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      color: Colors.blueGrey.shade500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new, size: 18, color: Colors.blueGrey.shade400),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final String author;
  final DateTime timestamp;
  final String text;

  const _CommentTile({
    required this.author,
    required this.timestamp,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('MMM d, h:mm a');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: Colors.blueGrey.shade100,
              child: Text(
                author.isNotEmpty ? author[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.blueGrey),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    author,
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.blueGrey.shade700,
                    ),
                  ),
                  Text(
                    formatter.format(timestamp),
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          text,
          style: GoogleFonts.roboto(
            fontSize: 13,
            height: 1.4,
            color: Colors.blueGrey.shade800,
          ),
        ),
      ],
    );
  }
}
