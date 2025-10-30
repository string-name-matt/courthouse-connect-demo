import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../../forms/providers/maintenance_provider.dart';
import '../../maintenance_board/dialogs/maintenance_queue_dialog.dart';
import '../dialogs/add_article_dialog.dart';
import '../dialogs/article_archive_dialog.dart';
import '../dialogs/article_scheduled_dialog.dart';

class ArticleManagementButtons extends ConsumerWidget {
  final bool allowAdmin;
  final bool allowClubDirectors;
  final bool allowCorporateDirectors;
  final VoidCallback? onViewMaintenanceRequests;
  final String newsSection; // 'important' or 'club'

  const ArticleManagementButtons({
    super.key,
    this.allowAdmin = true,
    this.allowClubDirectors = false,
    this.allowCorporateDirectors = false,
    this.onViewMaintenanceRequests,
    this.newsSection = 'important',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userDataProvider).asData?.value;
    final isAdmin = user?.isAdmin ?? false;
    final isClubDirector = user?.isClubDirector ?? false;
    final isCorporate =
        user?.jobTitle?.toLowerCase().contains('corporate') ?? false;
    final mobile = isMobile(context);

    final canShow = (allowAdmin && isAdmin) ||
        (allowClubDirectors && isClubDirector) ||
        (allowCorporateDirectors && isCorporate);

    if (!canShow) return const SizedBox.shrink();

    return mobile
        ? PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.blueGrey[700]),
            onSelected: (value) {
              switch (value) {
                case 'add':
                  _showAddArticleDialog(context, ref);
                  break;
                case 'archive':
                  _showArticleArchiveDialog(context, ref);
                  break;
                case 'scheduled':
                  _showArticleScheduledDialog(context, ref);
                  break;
                case 'maintenance':
                  onViewMaintenanceRequests?.call();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: 'add',
                  child: Text(
                    'Add Article',
                  )),
              const PopupMenuItem(
                  value: 'archive', child: Text('View Archive')),
              const PopupMenuItem(
                  value: 'scheduled', child: Text('View Scheduled')),
              if (onViewMaintenanceRequests != null)
                const PopupMenuItem(
                    value: 'maintenance',
                    child: Text('View Maintenance Requests')),
            ],
          )
        : Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => _showAddArticleDialog(context, ref),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Add Article',
                    style: TextStyle(color: Colors.white, fontSize: 13)),
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () => _showArticleArchiveDialog(context, ref),
                icon: const Icon(Icons.archive, color: Colors.white),
                label: const Text('View Archive',
                    style: TextStyle(color: Colors.white, fontSize: 13)),
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () => _showArticleScheduledDialog(context, ref),
                icon: const Icon(Icons.schedule, color: Colors.white),
                label: const Text('View Scheduled',
                    style: TextStyle(color: Colors.white, fontSize: 13)),
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
              ),
              if (onViewMaintenanceRequests != null) const SizedBox(width: 16),
              if (onViewMaintenanceRequests != null)
                Consumer(
                  builder: (context, ref, _) {
                    final user = ref.watch(userDataProvider).asData?.value;

                    final args =
                        (isAdmin: user?.isAdmin ?? false, club: user?.club);
                    final countAsync =
                        ref.watch(maintenanceRequestCountProvider(args));

                    return countAsync.when(
                      data: (count) => ElevatedButton.icon(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (context) => const MaintenanceQueueDialog(),
                        ),
                        icon: const Icon(Icons.build, color: Colors.white),
                        label: Text(
                            "Maintenance Requests${count > 0 ? ' ($count)' : ''}"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal[700],
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                      ),
                      loading: () => ElevatedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.build, color: Colors.white),
                        label: const Text("Maintenance Requests..."),
                      ),
                      error: (e, _) => ElevatedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.error),
                        label: const Text("Error loading"),
                      ),
                    );
                  },
                ),
            ],
          );
  }

  void _showAddArticleDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AddArticleDialog(newsSection: newsSection),
    );
  }

  void _showArticleArchiveDialog(BuildContext context, WidgetRef ref) {
    showDialog(context: context, builder: (_) => const ArticleArchiveDialog());
  }

  void _showArticleScheduledDialog(BuildContext context, WidgetRef ref) {
    showDialog(
        context: context, builder: (_) => const ArticleScheduledDialog());
  }
}
