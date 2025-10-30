import 'package:cached_network_image/cached_network_image.dart';
import 'package:ch_connect/features/authentication/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../models/user_model.dart';
import '../../../providers/app_user_provider.dart';
import '../../authentication/providers/user_provider.dart';
import '../../authentication/screens/login_screen.dart';
import '../../nfl_pool/providers/nfl_pool_provider.dart';
import '../models/quick_link_model.dart';
import '../screens/home/links/quick_links_section.dart';

class CustomDrawer extends ConsumerWidget {
  final UserModel? userData;
  final Function onItemTapped;
  final List<QuickLink> quickLinks;
  final int homeIndex;
  final int profileIndex;
  final int helpArticlesIndex;
  final int classConnectIndex;
  final int formsIndex;
  final int marketingBoardIndex;
  final int developerBoardIndex;

  final int adminIndex;
  final int formSubmissionsIndex;
  final int flaggedSubmissionsIndex;
  final int maintenanceBoardIndex;
  final int hrBoardIndex;
  final int settingsIndex;
  final bool isMobile;
  final bool isAdmin;
  final bool isMarketing;
  final int classScheduleIndex;
  final int nflPoolIndex;

  const CustomDrawer({
    Key? key,
    required this.userData,
    required this.onItemTapped,
    required this.quickLinks,
    required this.homeIndex,
    required this.profileIndex,
    required this.helpArticlesIndex,
    required this.classConnectIndex,
    required this.formsIndex,
    required this.adminIndex,
    required this.formSubmissionsIndex,
    required this.flaggedSubmissionsIndex,
    required this.maintenanceBoardIndex,
    required this.hrBoardIndex,
    required this.settingsIndex,
    required this.isMobile,
    required this.isAdmin,
    required this.marketingBoardIndex,
    required this.isMarketing,
    required this.classScheduleIndex,
    required this.nflPoolIndex,
    required this.developerBoardIndex,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    double drawerWidth = MediaQuery.of(context).size.width > 600 ? 420 : 320;

    return SizedBox(
      width: drawerWidth,
      child: Drawer(
        backgroundColor: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Header Section
            _buildDrawerHeader(context),
            // Navigation Tiles
            _buildNavigationTiles(context, ref),
            // Quick Links Section
            _buildQuickLinksSection(context),
            // Bottom Branding Image
            _buildBrandingImage(),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader(BuildContext context) {
    return DrawerHeader(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blueGrey.shade700,
            const Color(0xFF78909C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // CircleAvatar wrapping the network image
          CircleAvatar(
            radius: 35,
            backgroundColor: Colors.grey[300],
            child: ClipOval(
              child: CachedNetworkImage(
                imageUrl: userData!.profilePictureUrl.isNotEmpty
                    ? userData!.profilePictureUrl
                    : '',
                placeholder: (context, url) => CircleAvatar(
                  radius: 35,
                  backgroundColor: Colors.grey[300],
                  // Placeholder background color
                  child: const Icon(Icons.person,
                      color: Colors.grey), // Optional icon
                ),
                errorWidget: (context, url, error) => const CircleAvatar(
                  radius: 35,
                  backgroundImage:
                      AssetImage('assets/images/default_profile.png'),
                ),
                imageBuilder: (context, imageProvider) => Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                      image: imageProvider,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreetingMessage(userData!.firstName),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  userData!.jobTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationTiles(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final isDeveloper = ref.watch(isDeveloperProvider);
    final isNFLParticipant = ref.watch(isNFLPoolParticipantProvider);
    final isHrUser = ref.watch(appUserProvider).isHrUser;
    return Column(
      children: [
        // Main Navigation Items
        _buildListTile(
          context,
          leadingIcon: const HugeIcon(
              icon: HugeIcons.strokeRoundedHome05,
              size: 26,
              color: Colors.blueGrey),
          title: 'Dashboard',
          onTap: () => onItemTapped(homeIndex),
        ),
        _buildListTile(
          context,
          leadingIcon: const HugeIcon(
              icon: HugeIcons.strokeRoundedNote,
              size: 26,
              color: Colors.blueGrey),
          title: 'Forms',
          onTap: () => onItemTapped(formsIndex),
        ),
        _buildListTile(
          context,
          leadingIcon: const HugeIcon(
              icon: HugeIcons.strokeRoundedUser,
              size: 26,
              color: Colors.blueGrey),
          title: 'My Profile',
          onTap: () => onItemTapped(profileIndex),
        ),
        _buildListTile(
          context,
          leadingIcon: const HugeIcon(
              icon: HugeIcons.strokeRoundedHelpCircle,
              size: 26,
              color: Colors.blueGrey),
          title: 'Courtney\'s Corner',
          onTap: () => onItemTapped(
              helpArticlesIndex), // Define this index in MainScreen
        ),
        // NFL Pool - only show to participants
        isNFLParticipant.when(
          data: (isParticipant) => isParticipant
              ? _buildListTile(
                  context,
                  leadingIcon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedAmericanFootball,
                    size: 26,
                    color: Colors.blueGrey,
                  ),
                  title: 'NFL Pool',
                  onTap: () => onItemTapped(nflPoolIndex),
                )
              : const SizedBox.shrink(),
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        if (isAdmin)
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedCalendar01, // A more fitting icon
                size: 26,
                color: Colors.blueGrey),
            title: 'Class Schedules',
            onTap: () => onItemTapped(classScheduleIndex),
          ),
        if (isAdmin)
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedEquipmentGym03,
                size: 26,
                color: Colors.blueGrey),
            title: 'Class Connect',
            onTap: () => onItemTapped(
                classConnectIndex), // Define this index in MainScreen
          ),
        if (isMarketing)
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedMarketing,
                size: 26,
                color: Colors.blueGrey),
            title: 'Marketing Projects',
            onTap: () => onItemTapped(
                marketingBoardIndex), // Define this index in MainScreen
          ),
        if (isDeveloper)
          _buildListTile(
            context,
            leadingIcon: const Icon(Icons.developer_board, size: 26, color: Colors.blueGrey),
            title: 'Development Board',
            onTap: () => onItemTapped(developerBoardIndex),
          ),
        if (isDeveloper || isHrUser)
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedUserMultiple,
                size: 26,
                color: Colors.blueGrey),
            title: 'HR Board',
            onTap: () => onItemTapped(hrBoardIndex),
          ),

        // Settings - Admin Only
        if (isAdmin)
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedSettings01,
                size: 26,
                color: Colors.blueGrey),
            title: 'Settings',
            onTap: () => onItemTapped(settingsIndex),
          ),

        Tooltip(
          message: 'Logout of your account',
          child: ListTile(
            leading: const HugeIcon(
                icon: HugeIcons.strokeRoundedLogout03,
                size: 26,
                color: Colors.blueGrey),
            title: Text(
              'Logout',
              style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w800,
                  color: Colors.blueGrey,
                  fontSize: 14),
            ),
            onTap: () async {
              bool shouldLogout = await showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Logout'),
                  content: const Text(
                      'Are you sure you want to sign out of your account?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('No',
                          style: TextStyle(color: Colors.blueGrey)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Yes',
                          style: TextStyle(color: Colors.blueGrey)),
                    ),
                  ],
                ),
              );
              if (shouldLogout == true) {
                await ref.read(authServiceProvider).signOut();
                ref.invalidate(
                    userDataProvider); // Invalidate the user data provider

                // Navigate directly to the LoginScreen
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              }
            },
          ),
        ),
        // Admin Section
        if (isAdmin) ...[
          // Admin Section Header
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Admin Section',
                style: GoogleFonts.roboto(
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey,
                    fontSize: isMobile ? 20 : 22),
              ),
            ),
          ),
          Divider(
            color: Colors.blueGrey[200],
            thickness: 1,
          ),
          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedProfile,
                size: 26,
                color: Colors.blueGrey),
            title: 'Admin Dashboard',
            onTap: () =>
                onItemTapped(adminIndex), // Human Resources Section (Index 7)
          ),

          _buildListTile(
            context,
            leadingIcon: const HugeIcon(
                icon: HugeIcons.strokeRoundedAssignments,
                size: 26,
                color: Colors.blueGrey),
            title: 'Form Submissions',
            onTap: () => onItemTapped(formSubmissionsIndex),
          ),
          if (isDeveloper)
            _buildListTile(
              context,
              leadingIcon:
                  const Icon(Icons.flag, size: 26, color: Colors.blueGrey),
              title: 'Flagged Submissions',
              onTap: () => onItemTapped(9),
            ),
          if (isDeveloper)
            _buildListTile(
              context,
              leadingIcon: const HugeIcon(
                  icon: HugeIcons.strokeRoundedLicenseMaintenance,
                  size: 26,
                  color: Colors.blueGrey),
              title: 'Maintenance Board',
              onTap: () => onItemTapped(maintenanceBoardIndex),
            ),
        ],
      ],
    );
  }

  Widget _buildQuickLinksSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Adjusted header container
        const SizedBox(
          height: 20,
        ),
        Container(
          width: double.infinity, // Ensures the background spans the full width
          color: Colors.blueGrey[400],
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            'Quick Links',
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: isMobile ? 20 : 22,
            ),
          ),
        ),
        // Links section
        QuickLinksSection(
          quickLinks: quickLinks,
          onItemTapped: onItemTapped,
          isMobile: isMobile,
        ),
      ],
    );
  }

  Widget _buildBrandingImage() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Image.asset(
            'assets/images/ch_connect_menu_logo.png',
            height: 60,
          ),
        ),
        const SizedBox(height: 8), // Adds spacing between image and text
        const Text(
          '© 2025 Courthouse Media',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5), // Adds spacing between image and text
      ],
    );
  }

  Widget _buildListTile(BuildContext context,
      {required Widget leadingIcon,
      required String title,
      required Function onTap}) {
    return ListTile(
      leading: leadingIcon,
      title: Text(
        title,
        style: GoogleFonts.roboto(
            fontWeight: FontWeight.w800, color: Colors.blueGrey, fontSize: 14),
      ),
      onTap: () => onTap(),
    );
  }

  String _getGreetingMessage(String userName) {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning, $userName!';
    } else if (hour < 17) {
      return 'Good Afternoon, $userName!';
    } else {
      return 'Good Evening, $userName!';
    }
  }
}
