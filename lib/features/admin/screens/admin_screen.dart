import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../hr_board/hr_board_screen.dart';
import '../../../providers/app_user_provider.dart';
import '../../courtneys_corner/screens/article_management_screen.dart';
import '../developer/courtney_transcript_review_screen.dart';
import '../developer/possible_knowledgebase_additions_screen.dart';
import '../employee_management/employee_management_screen.dart';
import '../programs_management/programs_management_screen.dart';
import '../training_management/training_management_screen.dart';
import '../feedback_management/feedback_management_screen.dart';
import '../widgets/admin_sidebar.dart';
import 'admin_dashboard.dart';
import 'admin_settings_screen.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final appUser =
        ref.watch(appUserProvider); // ✅ use AppUser, not userDataProvider

    return Scaffold(
      body: Row(
        children: [
          AdminSidebar(
            selectedIndex: _selectedIndex,
            onItemTapped: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            appUser: appUser, // ✅ Pass evaluated AppUser instance
          ),
          Expanded(
            child: _buildContent(_selectedIndex),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return const AdminDashboard();
      case 1:
        return const EmployeeManagementScreen();
      case 2:
        return const ProgramsManagementScreen();
      case 3:
        return const TrainingManagementScreen();
      case 4:
        return const AdminSettingsScreen();
      case 5:
        return const HrBoardScreen();
      case 6:
        return const ArticleManagementScreen();
      case 100:
        return const CourtneyTranscriptReviewScreen();
      case 101:
        return const PossibleKnowledgebaseAdditionsScreen();
      case 102:
        return const PossibleKnowledgebaseAdditionsScreen();
      case 103:
        return const FeedbackManagementScreen();
      default:
        return const AdminDashboard();
    }
  }
}
