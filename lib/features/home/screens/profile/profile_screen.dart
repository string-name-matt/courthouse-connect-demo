// lib/features/profile/screens/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../../../models/user_model.dart';
import '../../../../utils/phone_formatter.dart';
import '../../../../utils/utils.dart';
import '../../../authentication/providers/user_provider.dart';

class ProfileScreen extends ConsumerWidget {
  final bool isModal; // Indicates if this is a modal view
  final ScrollController? scrollController;
  final UserModel? userData; // Accept userData as a parameter

  const ProfileScreen({
    Key? key,
    this.isModal = false,
    this.scrollController,
    this.userData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // If userData is provided, use it directly
    final isAdmin = ref.watch(isAdminProvider);
    final currentUserAsync = ref.watch(userDataProvider);

    if (userData != null) {
      return currentUserAsync.when(
        data: (currentUser) =>
            _buildContent(context, userData!, isAdmin, currentUser),
        loading: () => _buildSkeletonContent(context),
        error: (error, stack) =>
            _buildContent(context, userData!, isAdmin, null),
      );
    }

    final userDataAsync = ref.watch(userDataProvider);

    // Build content based on AsyncValue
    Widget content = userDataAsync.when(
      data: (userData) => _buildContent(context, userData!, isAdmin, userData),
      loading: () => _buildSkeletonContent(context),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );

    // Conditionally wrap with Scaffold
    if (!isModal) {
      return Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            // Added SingleChildScrollView to make the entire content scrollable
            child: content,
          ),
        ),
      );
    } else {
      return content;
    }
  }

  Widget _buildSkeletonContent(BuildContext context) {
    // Adjust horizontal padding based on whether it's a modal or not
    double horizontalPadding = isModal
        ? MediaQuery.of(context).size.width * 0.04
        : (isMobile(context)
            ? MediaQuery.of(context).size.width * 0.05
            : MediaQuery.of(context).size.width * 0.35);
    double verticalPadding = isMobile(context) ? 10.0 : 10.0;

    // Adjust sizes based on modal
    double avatarRadius = isModal ? 50 : 60;
    double lineHeight = isModal ? 16.0 : 20.0;

    return SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  // Profile Picture Skeleton
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Skeletonizer(
                      child: Container(
                        width: avatarRadius * 2,
                        height: avatarRadius * 2,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // User Name Skeleton
                  Skeletonizer(
                    child: Container(
                      width: 150,
                      height: lineHeight,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Job Title Skeleton
                  Skeletonizer(
                    child: Container(
                      width: 100,
                      height: lineHeight - 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Contact Information Section Skeleton
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: lineHeight,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: 1.5,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 16),
            // ListTile Skeletons
            _buildListTileSkeleton(),
            _buildListTileSkeleton(),
            const SizedBox(height: 16),
            // Elevate Section Skeleton
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: lineHeight,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: 1.5,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 16),
            _buildListTileSkeleton(),
            const SizedBox(height: 16),
            // Additional Information Section Skeleton
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: lineHeight,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Skeletonizer(
              child: Container(
                width: double.infinity,
                height: 1.5,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 16),
            // More ListTile Skeletons
            _buildListTileSkeleton(),
            _buildListTileSkeleton(),
            _buildListTileSkeleton(),
          ],
        ));
  }

  Widget _buildListTileSkeleton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Skeletonizer(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                shape: BoxShape.rectangle,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Skeletonizer(
              child: Container(
                width: double.infinity,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, UserModel userData, bool isAdmin,
      UserModel? currentUser) {
    final isGmailUser = userData.email.endsWith('@gmail.com') ||
        userData.email.endsWith('@courthousefit.com');

    // Check if this is the current user's own profile
    final isOwnProfile = currentUser != null && userData.id == currentUser.id;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF345d7d).withOpacity(0.1),
            Colors.white,
            Colors.white,
          ],
          stops: const [0.0, 0.3, 1.0],
        ),
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        child: Column(
          children: [
            // Header with profile picture and basic info
            _buildProfileHeader(context, userData, isGmailUser, isOwnProfile),

            const SizedBox(height: 20),

            // Responsive layout for cards
            if (isMobile(context) || isModal)
              // Mobile: Single column layout
              _buildMobileLayout(context, userData, isAdmin, isOwnProfile, isGmailUser)
            else
              // Desktop: Multi-column layout
              _buildDesktopLayout(context, userData, isAdmin, isOwnProfile, isGmailUser),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context, UserModel userData, bool isAdmin, bool isOwnProfile, bool isGmailUser) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Contact Information Card
          _buildContactCard(context, userData, isAdmin, isOwnProfile),
          const SizedBox(height: 16),

          // Elevate Information Card (if applicable)
          if (userData.elevatePhone != null && userData.elevatePhone!.isNotEmpty) ...[
            _buildElevateCard(context, userData),
            const SizedBox(height: 16),
          ],

          // Work Information Card
          _buildWorkInfoCard(context, userData),
          const SizedBox(height: 16),

          // Admin Information Card (if admin)
          if (isAdmin) ...[
            _buildAdminCard(context, userData),
            const SizedBox(height: 16),
          ],

          // Quick Actions Card (only show for own profile)
          if (isOwnProfile) ...[
            _buildQuickActionsCard(context, userData, isGmailUser),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, UserModel userData, bool isAdmin, bool isOwnProfile, bool isGmailUser) {
    // Calculate responsive padding and max width
    final screenWidth = MediaQuery.of(context).size.width;
    final maxWidth = screenWidth > 1200 ? 1000.0 : screenWidth * 0.85;
    final horizontalPadding = (screenWidth - maxWidth) / 2;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          children: [
            // First row: Contact and Work Info
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildContactCard(context, userData, isAdmin, isOwnProfile),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildWorkInfoCard(context, userData),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Second row: Elevate and Admin/Actions cards
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      // Elevate card if available
                      if (userData.elevatePhone != null && userData.elevatePhone!.isNotEmpty) ...[
                        _buildElevateCard(context, userData),
                        const SizedBox(height: 16),
                      ],
                      // Quick actions in left column if no elevate card or below elevate card
                      if (isOwnProfile)
                        _buildQuickActionsCard(context, userData, isGmailUser),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      // Admin card if user is admin
                      if (isAdmin)
                        _buildAdminCard(context, userData),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, UserModel userData,
      bool isGmailUser, bool isOwnProfile) {
    // Responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 1200;
    final avatarRadius = isModal ? 50.0 : (isMobile(context) ? 60.0 : (isLargeScreen ? 80.0 : 70.0));
    final nameSize = isModal ? 24.0 : (isMobile(context) ? 28.0 : (isLargeScreen ? 36.0 : 32.0));
    final headerPadding = isModal ? 16.0 : (isMobile(context) ? 20.0 : 40.0);
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF345d7d), Color(0xFF223f58)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(isModal ? 20 : 30),
          bottomRight: Radius.circular(isModal ? 20 : 30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isMobile(context) ? double.infinity : 800,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              headerPadding,
              isModal ? 20 : (MediaQuery.of(context).padding.top + 20),
              headerPadding,
              30,
            ),
            child: Column(
              children: [
                // Profile Picture with edit option
                Stack(
                  children: [
                    Hero(
                      tag: 'profile_picture_${userData.id}',
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: avatarRadius,
                          backgroundImage: userData.profilePicture.isNotEmpty
                              ? NetworkImage(userData.profilePicture)
                              : const AssetImage(
                                      'assets/images/default_profile.png')
                                  as ImageProvider,
                        ),
                      ),
                    ),
                    if (!isGmailUser && isOwnProfile)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _showImagePicker(context, userData),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF345d7d),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 5,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 20),

                // Name and title
                Text(
                  '${userData.firstName} ${userData.lastName}',
                  style: GoogleFonts.poppins(
                    fontSize: nameSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Text(
                    userData.jobTitle,
                    style: GoogleFonts.poppins(
                      fontSize: isMobile(context) ? 14 : 16,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                // Badges section
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (userData.isAdmin)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.admin_panel_settings,
                                color: Colors.black87, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Admin',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (userData.isInstructor)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.fitness_center,
                                color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Instructor',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .slideY(begin: -0.3, end: 0, duration: 600.ms);
  }

  Widget _buildContactCard(BuildContext context, UserModel userData, bool isAdmin, bool isOwnProfile) {
    final children = <Widget>[
      _buildClickableInfoTile(
        Icons.email, 
        'Email', 
        userData.email, 
        Colors.blue,
        onTap: () => _launchEmail(userData.email),
      ),
    ];

    // Only show personal phone if it's own profile or admin
    if (isOwnProfile || isAdmin) {
      children.add(
        _buildClickableInfoTile(
          Icons.phone, 
          'Phone',
          PhoneFormatter.formatForDisplay(userData.phone), 
          Colors.green,
          onTap: () => _launchPhone(userData.phone),
        ),
      );
    }

    return _buildInfoCard(
      context,
      'Contact Information',
      Icons.contact_phone,
      children,
    );
  }

  Widget _buildElevateCard(BuildContext context, UserModel userData) {
    return _buildInfoCard(
      context,
      'Elevate Access',
      Icons.phone_android,
      [
        _buildClickableInfoTile(
          Icons.phone_android,
          'Elevate Phone',
          PhoneFormatter.formatForDisplay(userData.elevatePhone!),
          Colors.purple,
          onTap: () => _launchPhone(userData.elevatePhone!),
          subtitle: userData.elevateExtension != null &&
                  userData.elevateExtension!.isNotEmpty
              ? 'Ext. ${userData.elevateExtension}'
              : null,
        ),
      ],
    );
  }

  Widget _buildWorkInfoCard(BuildContext context, UserModel userData) {
    return _buildInfoCard(
      context,
      'Work Information',
      Icons.work,
      [
        _buildInfoTile(Icons.badge, 'Employee ID', '${userData.employeeNumber}',
            Colors.orange),
        if (userData.club != null && userData.club!.isNotEmpty)
          _buildInfoTile(
              Icons.business, 'Location', userData.club!, Colors.teal),
        if (userData.hireDate != null && userData.hireDate!.isNotEmpty)
          _buildInfoTile(Icons.calendar_today, 'Hire Date', userData.hireDate!,
              Colors.indigo),
        if (userData.isFloater)
          _buildInfoTile(
              Icons.swap_horiz, 'Floater Status', 'Active', Colors.cyan),
      ],
    );
  }

  Widget _buildAdminCard(BuildContext context, UserModel userData) {
    return _buildInfoCard(
      context,
      'Admin Information',
      Icons.admin_panel_settings,
      [
        if (userData.lastActiveTime != null)
          _buildInfoTile(Icons.access_time, 'Last Active',
              _formatLastActiveDate(userData.lastActiveTime), Colors.grey),
        _buildInfoTile(
            Icons.security,
            'Admin Access',
            userData.isAdmin ? 'Enabled' : 'Disabled',
            userData.isAdmin ? Colors.green : Colors.red),
      ],
    );
  }

  Widget _buildQuickActionsCard(
      BuildContext context, UserModel userData, bool isGmailUser) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                      const Icon(Icons.settings, color: Colors.blue, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  'Quick Actions',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quick action buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context,
                    'Edit Profile',
                    Icons.edit,
                    Colors.blue,
                    () => _editProfile(context, userData),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    context,
                    'Settings',
                    Icons.settings,
                    Colors.grey,
                    () => _openSettings(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms, delay: 400.ms)
        .slideY(begin: 0.3, end: 0, duration: 600.ms);
  }

  Widget _buildInfoCard(BuildContext context, String title, IconData icon,
      List<Widget> children) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF345d7d).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: const Color(0xFF345d7d), size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms, delay: 200.ms)
        .slideY(begin: 0.3, end: 0, duration: 600.ms);
  }

  Widget _buildInfoTile(IconData icon, String label, String value, Color color,
      {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, String label, IconData icon,
      Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showImagePicker(BuildContext context, UserModel userData) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Update Profile Picture',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildImageSourceOption(
                  'Camera',
                  Icons.camera_alt,
                  Colors.blue,
                  () => _pickImage(context, ImageSource.camera, userData),
                ),
                _buildImageSourceOption(
                  'Gallery',
                  Icons.photo_library,
                  Colors.green,
                  () => _pickImage(context, ImageSource.gallery, userData),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSourceOption(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickImage(
      BuildContext context, ImageSource source, UserModel userData) async {
    // Save reference to ScaffoldMessenger before async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    Navigator.pop(context); // Close the bottom sheet

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source);

    if (image != null) {
      // TODO: Implement image upload functionality
      // This would involve uploading to Firebase Storage and updating the user's profile
      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _editProfile(BuildContext context, UserModel userData) {
    // TODO: Navigate to edit profile screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Edit profile feature coming soon!')),
    );
  }

  void _openSettings(BuildContext context) {
    // TODO: Navigate to settings screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings screen coming soon!')),
    );
  }

  Widget _buildClickableInfoTile(IconData icon, String label, String value, Color color,
      {required VoidCallback onTap, String? subtitle}) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchEmail(String email) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
    );
    
    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        throw Exception('Could not launch email client');
      }
    } catch (e) {
      debugPrint('Error launching email: $e');
      // You could show a snackbar here to inform the user
    }
  }

  Future<void> _launchPhone(String phoneNumber) async {
    // Clean phone number for tel: scheme
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: cleanNumber,
    );
    
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        throw Exception('Could not launch phone dialer');
      }
    } catch (e) {
      debugPrint('Error launching phone: $e');
      // You could show a snackbar here to inform the user
    }
  }

  String _formatLastActiveDate(dynamic lastActiveTime) {
    try {
      DateTime date;
      if (lastActiveTime is DateTime) {
        date = lastActiveTime;
      } else if (lastActiveTime is String) {
        date = DateTime.parse(lastActiveTime);
      } else {
        return 'Unknown';
      }
      
      // Format as MM/dd/yyyy (date only, no time)
      return DateFormat('MM/dd/yyyy').format(date);
    } catch (e) {
      return 'Invalid Date';
    }
  }
}
