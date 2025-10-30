import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../authentication/providers/user_provider.dart';

/// A dialog widget to display an instructor's profile with a premium design.
class InstructorProfileDialog extends ConsumerWidget {
  const InstructorProfileDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);

    return userData.when(
      data: (user) {
        if (user == null || user.isInstructor == false) {
          return AlertDialog(
            title: const Text('Error'),
            content: const Text('No instructor profile available.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        }

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          elevation: 8.0,
          backgroundColor: Colors.white,
          child: Container(
            width: 650, // Increased width for a premium feel
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blueGrey[50]!, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 5,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Header with Dynamic Image and Name
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[300],
                          child: ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: user.profilePicture.isNotEmpty
                                  ? user.profilePicture
                                  : '',
                              placeholder: (context, url) => const CircleAvatar(
                                radius: 50,
                                backgroundColor: Colors.grey,
                              ),
                              errorWidget: (context, url, error) => const CircleAvatar(
                                radius: 50,
                                backgroundImage:
                                AssetImage('assets/images/default_profile.png'),
                              ),
                              imageBuilder: (context, imageProvider) => Container(
                                width: 100,
                                height: 100,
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
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.green[600],
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check, size: 16, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${user.firstName} ${user.lastName}',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w900,
                              color: Colors.blueGrey[900],
                              fontSize: 28,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          Text(
                            'Teaches: ${user.classesTaught.join(', ') ?? 'N/A'}',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              color: Colors.blueGrey[600],
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Certified Instructor',
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              color: Colors.blueGrey[400],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Stats Section with Progress Indicators
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        _buildStatRowWithProgress('February Classes', user.classesTaught.length.toString(), 0.6),
                        Divider(height: 1, color: Colors.grey[300]),
                        _buildStatRowWithProgress('Lifetime Classes Taught', '42', 0.75), // Dummy data
                        Divider(height: 1, color: Colors.grey[300]),
                        _buildStatRowWithProgress('Sub Requests Pending', '2', 0.2), // Dummy data
                        Divider(height: 1, color: Colors.grey[300]),
                        _buildStatRowWithProgress('Class Counts Needed', '1', 0.1), // Dummy data
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Additional Info
                Text(
                  'Experience: 5+ years in fitness training', // Dummy data
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    color: Colors.blueGrey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Specialties: Yoga, HIIT, Strength Training', // Dummy data
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    color: Colors.blueGrey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                // const SizedBox(height: 24),
                // // Action Button with Premium Design
                // ElevatedButton.icon(
                //   icon: const Icon(Icons.edit, size: 20),
                //   label: const Text(
                //     'Edit Profile',
                //     style: TextStyle(fontSize: 16),
                //   ),
                //   style: ElevatedButton.styleFrom(
                //     backgroundColor: Colors.blueGrey[800],
                //     foregroundColor: Colors.white,
                //     padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                //     elevation: 4,
                //   ),
                //   onPressed: () {
                //     // TODO: Implement edit profile logic
                //     ScaffoldMessenger.of(context).showSnackBar(
                //       const SnackBar(content: Text('Edit profile feature coming soon!')),
                //     );
                //   },
                // ),
              ],
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AlertDialog(
        title: const Text('Error'),
        content: Text('Error loading profile: $error'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Helper method to build a stat row with a progress indicator.
  Widget _buildStatRowWithProgress(String label, String value, double progress) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            children: [
              Text(
                value,
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[900],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 80,
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blueGrey[700]!),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}