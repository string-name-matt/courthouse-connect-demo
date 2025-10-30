import 'package:ch_connect/features/class_scheduling/widgets/quick_link_widget.dart';
import 'package:ch_connect/features/class_scheduling/widgets/setting_button.dart';
import 'package:ch_connect/features/class_scheduling/widgets/view_classes_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../providers/class_provider.dart'; // Correct import
import 'add_class_menu.dart';
import 'instructor_management_button.dart';
import 'my_instructor_profile_button.dart';

class AdminQuickLinks extends ConsumerWidget {
  const AdminQuickLinks({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);
    final classData = ref.watch(classProvider);

    return userData.when(
      data: (user) {
        if (user == null || !user.isAdmin) {
          return const SizedBox(); // Hide if not an admin
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MyInstructorProfileButton(),
            const SettingsButton(),
            ViewClassesMenu(
              userEmail: user.email,
              classData: classData,
            ),
            const AddClassMenu(),
            const InstructorManagementButton(),
            QuickLinkWidget(
              icon: Icons.folder_copy,
              tooltip: "Run Report",
              onTap: () {},
            ),
          ],
        );
      },
      loading: () => const SizedBox(),
      error: (error, stack) => const SizedBox(),
    );
  }
}
