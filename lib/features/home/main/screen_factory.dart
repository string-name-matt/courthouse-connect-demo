// lib/features/home/screens/screen_factory.dart

import 'package:ch_connect/features/admin/employee_management/employee_management_screen.dart';
// Make sure to import your new screen
import 'package:ch_connect/features/class_scheduling/screens/class_schedule_screen.dart';
//... other imports
import 'package:ch_connect/features/marketing_board/screens/marketing_board_screen.dart';
import 'package:flutter/material.dart';

import '../../../developer_board/developer_board_screen.dart';
import '../../../hr_board/hr_board_screen.dart';
import '../../../models/user_model.dart';
import '../../admin/screens/admin_screen.dart';
import '../../admin/screens/admin_settings_screen.dart';
import '../../chat/chat_list.dart';
import '../../chat/chat_screen.dart';
import '../../chatbot/screens/chatbot_screen.dart';
import '../../class_scheduling/screens/instructor_dashboard.dart';
import '../../courtneys_corner/screens/help_articles_screen.dart';
import '../../directory/screens/directory_screen.dart';
import '../../flagged_submissions/screens/flagged_submissions_screen.dart';
import '../../forms/form_screen.dart';
import '../../forms/form_submissions/form_submissions_screen.dart';
import '../../maintenance_board/screens/maintenance_board_screen.dart';
import '../../nfl_pool/screens/nfl_pool_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/profile/profile_screen.dart';

class ScreenFactory {
  final ValueNotifier<int> selectedIndexNotifier;

  ScreenFactory({required this.selectedIndexNotifier});

  List<Widget> buildScreens(
    BuildContext context, {
    required Function(UserModel) onConversationSelected,
    required VoidCallback onChatbotSelected,
    required bool isMobile,
    required bool isBetaTester,
    required VoidCallback onCourtneysCorner,
  }) {
    return [
      HomeScreen(selectedIndexNotifier: selectedIndexNotifier), // 0
      EmployeeDirectory(selectedIndexNotifier: selectedIndexNotifier), // 1
      ChatList(
        // 2
        isBetaTester: isBetaTester,
        onCourtneysCorner: onCourtneysCorner,
        onConversationSelected: (UserModel user) {
          if (isMobile) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  user: user,
                  isEmbedded: false,
                ),
              ),
            );
          } else {
            onConversationSelected(user);
          }
        },
        onChatbotSelected: () {
          if (!isBetaTester) {
            onCourtneysCorner();
            return;
          }
          if (isMobile) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ChatbotScreen(
                  initialQuery: '',
                  isEmbedded: false,
                ),
              ),
            );
          } else {
            onChatbotSelected();
          }
        },
      ),
      FormScreen(selectedIndexNotifier: selectedIndexNotifier), // 3
      const ProfileScreen(), // 4
      const HelpArticlesScreen(), // 5
      const InstructorDashboard(), // 6 (This is now correctly preserved)
      const AdminScreen(), // 7
      const FormSubmissionsScreen(), // 8
      const FlaggedSubmissionsScreen(), // 9
      const MaintenanceBoardScreen(), // 10
      const EmployeeManagementScreen(), // 11
      const MarketingBoardScreen(), // 12
      const ClassScheduleScreen(), // 13
      const NFLPoolScreen(), // 14
      const HrBoardScreen(), // 15 (HR Board)
      const AdminSettingsScreen(), // 16 (Admin Settings)
      const DeveloperBoardScreen(), // 17 (Developer Board)
    ];
  }
}
