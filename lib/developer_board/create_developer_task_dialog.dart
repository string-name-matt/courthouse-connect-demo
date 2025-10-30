import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'developer_board_provider.dart';
import 'developer_task_model.dart';

class CreateDeveloperTaskDialog extends ConsumerStatefulWidget {
  const CreateDeveloperTaskDialog({super.key});

  @override
  ConsumerState<CreateDeveloperTaskDialog> createState() =>
      _CreateDeveloperTaskDialogState();
}

class _CreateDeveloperTaskDialogState
    extends ConsumerState<CreateDeveloperTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  final TextEditingController _assigneesController = TextEditingController();
  final TextEditingController _watchersController = TextEditingController();
  final TextEditingController _relatedTicketController = TextEditingController();
  final TextEditingController _githubUrlController = TextEditingController();
  final TextEditingController _designUrlController = TextEditingController();
  DateTime? _dueDate;

  String _selectedStatus = 'backlog';
  String _selectedPriority = 'medium';
  bool _isSaving = false;

  final List<String> _statusOptions = const [
    'backlog',
    'in_progress',
    'review',
    'qa',
    'blocked',
    'done',
  ];

  final List<String> _priorityOptions = const [
    'low',
    'medium',
    'high',
    'critical',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    _assigneesController.dispose();
    _watchersController.dispose();
    _relatedTicketController.dispose();
    _githubUrlController.dispose();
    _designUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('Unable to determine current user');
      }

      List<String> parseList(TextEditingController controller) => controller.text
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();

      final tags = parseList(_tagsController);
      final assignees = parseList(_assigneesController);
      final watchers = parseList(_watchersController);

      final searchIndex = DeveloperTask.buildSearchIndex(
        title: _titleController.text,
        description: _descriptionController.text,
        priority: _selectedPriority,
        tags: tags,
        assignees: assignees,
        relatedTicket: _relatedTicketController.text,
      );

      final newTask = DeveloperTask(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _selectedStatus,
        priority: _selectedPriority,
        tags: tags,
        assignees: assignees,
        watchers: watchers,
        createdBy: userId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        dueDate: _dueDate,
        githubUrl:
            _githubUrlController.text.trim().isNotEmpty ? _githubUrlController.text.trim() : null,
        designUrl:
            _designUrlController.text.trim().isNotEmpty ? _designUrlController.text.trim() : null,
        relatedTicket: _relatedTicketController.text.trim().isNotEmpty
            ? _relatedTicketController.text.trim()
            : null,
        activityCount: 0,
        commentCount: 0,
        searchIndex: searchIndex,
      );

      final service = ref.read(developerBoardServiceProvider);
      await service.createTask(newTask);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Development task created successfully')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating task: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 820),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              alignment: Alignment.centerLeft,
              child: const Text(
                'New Development Task',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          hintText: 'e.g. Implement authentication flow',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Summary',
                          hintText: 'Describe the implementation details or acceptance criteria',
                          border: OutlineInputBorder(),
                        ),
                        minLines: 4,
                        maxLines: 6,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a summary';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedStatus,
                              items: _statusOptions
                                  .map((status) => DropdownMenuItem(
                                        value: status,
                                        child: Text(_formatStatus(status)),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedStatus = value);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Status',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedPriority,
                              items: _priorityOptions
                                  .map((priority) => DropdownMenuItem(
                                        value: priority,
                                        child: Text(_formatPriority(priority)),
                                      ))
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedPriority = value);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Priority',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _pickDueDate,
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Target date',
                                  border: OutlineInputBorder(),
                                  suffixIcon: Icon(Icons.calendar_today),
                                ),
                                child: Text(
                                  _dueDate != null
                                      ? _formatDate(_dueDate!)
                                      : 'No date selected',
                                  style: TextStyle(
                                    color: _dueDate != null
                                        ? Colors.blueGrey.shade800
                                        : Colors.blueGrey.shade300,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _relatedTicketController,
                              decoration: const InputDecoration(
                                labelText: 'Related ticket or document',
                                hintText: 'e.g. JIRA-123, Spec doc link',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _tagsController,
                        decoration: const InputDecoration(
                          labelText: 'Tags',
                          hintText: 'Comma separated values (e.g. ui, api, release)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _assigneesController,
                        decoration: const InputDecoration(
                          labelText: 'Assignees',
                          hintText: 'Comma separated names or emails',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _watchersController,
                        decoration: const InputDecoration(
                          labelText: 'Watchers',
                          hintText: 'Comma separated names for visibility',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _githubUrlController,
                              decoration: const InputDecoration(
                                labelText: 'GitHub or repository link',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _designUrlController,
                              decoration: const InputDecoration(
                                labelText: 'Design / reference link',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveTask,
                    icon: _isSaving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Create task'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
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

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
