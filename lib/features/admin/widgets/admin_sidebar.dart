import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../providers/app_user_provider.dart';

class AdminSidebar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final AppUser appUser;

  const AdminSidebar({
    Key? key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.appUser,
  }) : super(key: key);

  @override
  _AdminSidebarState createState() => _AdminSidebarState();
}

class _AdminSidebarState extends State<AdminSidebar>
    with SingleTickerProviderStateMixin {
  bool isCollapsed = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    // Default to not collapsed.
    isCollapsed = false;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animationController.value = isCollapsed ? 0.0 : 1.0;
    // After the first frame, check if we are on mobile and collapse if necessary.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isMobile = MediaQuery.of(context).size.width < 600;
      if (isMobile && !isCollapsed) {
        setState(() {
          isCollapsed = true;
          _animationController.reverse();
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double sidebarWidth = isCollapsed ? 60 : 250;
    final appUser = widget.appUser;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: sidebarWidth,
      color: Colors.blueGrey[800],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                if (isCollapsed)
                  Tooltip(
                    message: "View Dashboard",
                    child: _buildNavItem(
                      icon: Icons.dashboard,
                      label: "Dashboard",
                      index: 0,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.dashboard,
                    label: "Dashboard",
                    index: 0,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Manage Employees",
                    child: _buildNavItem(
                      icon: Icons.people,
                      label: "Employee Management",
                      index: 1,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.people,
                    label: "Employee Management",
                    index: 1,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Manage Programs",
                    child: _buildNavItem(
                      icon: Icons.sports_volleyball,
                      label: "Programs Management",
                      index: 2,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.sports_volleyball,
                    label: "Programs Management",
                    index: 2,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Manage Training",
                    child: _buildNavItem(
                      icon: Icons.fitness_center,
                      label: "Training Management",
                      index: 3,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.fitness_center,
                    label: "Training Management",
                    index: 3,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Employee Feedback",
                    child: _buildNavItem(
                      icon: Icons.group,
                      label: "Employee Feedback",
                      index: 5,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.feedback,
                    label: "Employee Feedback",
                    index: 103,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Manage Courtney's Corner",
                    child: _buildNavItem(
                      icon: Icons.help_center,
                      label: "Courtney's Corner",
                      index: 6,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.help_center,
                    label: "Courtney's Corner",
                    index: 6,
                  ),
                if (isCollapsed)
                  Tooltip(
                    message: "Show Settings",
                    child: _buildNavItem(
                      icon: Icons.settings,
                      label: "Settings",
                      index: 4,
                    ),
                  )
                else
                  _buildNavItem(
                    icon: Icons.settings,
                    label: "Settings",
                    index: 4,
                  ),
                if (widget.appUser.isDeveloper) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: isCollapsed
                        ? const Tooltip(
                            message: "Developer Tools",
                            child: Icon(Icons.code, color: Colors.white70),
                          )
                        : const Text(
                            "Developer Tools",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0, right: 8.0),
                    child: Divider(
                      color: Colors.blueGrey[200],
                      thickness: 1,
                    ),
                  ),
                  // ---- Courtney Tools Section ----
                  Padding(
                    padding: isCollapsed
                        ? const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10)
                        : const EdgeInsets.only(left: 22, bottom: 4, top: 4),
                    child: isCollapsed
                        ? const Tooltip(
                            message: "Courtney Chatbot",
                            child: Icon(Icons.chat_bubble_outline,
                                color: Colors.white54),
                          )
                        : const Text(
                            "Courtney Chatbot",
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.4,
                            ),
                          ),
                  ),
                  _buildNavItem(
                    icon: Icons.history_edu,
                    label: "Transcripts",
                    index: 100,
                  ),
                  _buildNavItem(
                    icon: Icons.lightbulb,
                    label: "Possible Additions",
                    index: 101,
                  ),

                  _buildNavItem(
                    icon: HugeIcons.strokeRoundedPenTool01,
                    label: "Prompt Adjustments",
                    index: 102,
                  ),

                  // Padding(
                  //   padding: isCollapsed
                  //       ? const EdgeInsets.symmetric(
                  //           horizontal: 16, vertical: 10)
                  //       : const EdgeInsets.only(left: 22, bottom: 4, top: 4),
                  //   child: isCollapsed
                  //       ? const Tooltip(
                  //           message: "Maintenance Courtney",
                  //           child: Icon(Icons.chat_bubble_outline,
                  //               color: Colors.white54),
                  //         )
                  //       : const Text(
                  //           "Maintenance Courtney",
                  //           style: TextStyle(
                  //             color: Colors.white54,
                  //             fontSize: 14,
                  //             fontWeight: FontWeight.w500,
                  //             letterSpacing: 0.4,
                  //           ),
                  //         ),
                  // ),
                  // _buildNavItem(
                  //   icon: Icons.history_edu,
                  //   label: "Transcripts",
                  //   index: 100,
                  // ),
                  // _buildNavItem(
                  //   icon: Icons.lightbulb,
                  //   label: "Possible Additions",
                  //   index: 101,
                  // ),
                  // _buildNavItem(
                  //   icon: HugeIcons.strokeRoundedPenTool01,
                  //   label: "Prompt Adjustments",
                  //   index: 102,
                  // ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 80,
      color: Colors.blueGrey[900],
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      child: Row(
        children: [
          if (!isCollapsed)
            Expanded(
              child: AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _animationController.value,
                    child: const Text(
                      "Admin",
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
          IconButton(
            icon: Icon(
              isCollapsed ? Icons.arrow_forward_ios : Icons.arrow_back_ios,
              color: Colors.white,
              size: isCollapsed ? 16.0 : 24.0,
            ),
            onPressed: () {
              setState(() {
                isCollapsed = !isCollapsed;
                if (isCollapsed) {
                  _animationController.reverse();
                } else {
                  _animationController.forward();
                }
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    bool isSelected = widget.selectedIndex == index;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: SizedBox(
        width: 15,
        child: Icon(icon, color: isSelected ? Colors.amber : Colors.white),
      ),
      title: isCollapsed
          ? null
          : AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Opacity(
                  opacity: _animationController.value,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.amber : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                );
              },
            ),
      selected: isSelected,
      onTap: () {
        widget.onItemTapped(index);
      },
    );
  }
}
