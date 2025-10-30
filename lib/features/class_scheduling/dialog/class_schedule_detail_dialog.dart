import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/schedule_provider.dart';

/// Dialog showing details for a scheduled class instance.
class ClassDetailDialog extends ConsumerStatefulWidget {
  const ClassDetailDialog({
    Key? key,
    required this.eventId,
    required this.className,
  }) : super(key: key);

  final int eventId;
  final String className;

  @override
  ConsumerState<ClassDetailDialog> createState() => _ClassDetailDialogState();
}

class _ClassDetailDialogState extends ConsumerState<ClassDetailDialog> {
  bool _showFullDescription = false;

  @override
  Widget build(BuildContext context) {
    final classDetailAsync = ref.watch(classDetailProvider(widget.eventId));
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: EdgeInsets.zero,
      backgroundColor: Colors.grey[50],
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: classDetailAsync.when(
                loading: () => const SizedBox(
                  height: 64,
                  child: Center(child: CircularProgressIndicator(color: Colors.white)),
                ),
                error: (e, s) => Text(
                  widget.className,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                data: (details) => Column(
                  children: [
                    if (_showFullDescription)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: Colors.white),
                          onPressed: () => setState(() => _showFullDescription = false),
                          icon: const Icon(Icons.arrow_back_ios, size: 16),
                          label: const Text('Back'),
                        ),
                      ),
                    if (!_showFullDescription) ...[
                      Text(
                        details.timeRange,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        details.dayOfWeek,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  child: classDetailAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(child: Text('Error: $err')),
                    data: (details) {
                      final descriptionToShow = _showFullDescription
                          ? details.fullDescription ?? details.shortDescription
                          : details.shortDescription;

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.className,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                color: Colors.grey.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                details.duration,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          Text(
                            descriptionToShow,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey.shade800,
                              height: 1.5,
                            ),
                          ),
                          if (details.hasFullDescription && !_showFullDescription)
                            Padding(
                              padding: const EdgeInsets.only(top: 16.0),
                              child: TextButton(
                                onPressed: () =>
                                    setState(() => _showFullDescription = true),
                                child: const Text('View Full Description'),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CLOSE'),
        ),
      ],
    );
  }
}
