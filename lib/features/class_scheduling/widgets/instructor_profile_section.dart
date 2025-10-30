import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../authentication/providers/user_provider.dart';
import '../widgets/admin_quick_links.dart';

class InstructorProfileSection extends ConsumerWidget {
  const InstructorProfileSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);

    return userData.when(
      data: (user) {
        if (user == null || user.isInstructor == false) {
          return const SizedBox(); // Hide if user is not an instructor
        }

        // Prepare the "Teaches" text
        final classesTaught = user.classesTaught;
        String teachesText;
        String tooltipText;
        const maxDisplayedClasses = 3;

        if (classesTaught.isEmpty) {
          teachesText = 'Teaches: None';
          tooltipText = 'No classes taught';
        } else if (classesTaught.length <= maxDisplayedClasses) {
          teachesText = 'Teaches: ${classesTaught.join(', ')}';
          tooltipText = teachesText;
        } else {
          final displayedClasses =
              classesTaught.take(maxDisplayedClasses).join(', ');
          final remainingCount = classesTaught.length - maxDisplayedClasses;
          teachesText = 'Teaches: $displayedClasses +$remainingCount more';
          tooltipText = 'Teaches:\n${classesTaught.join('\n')}';
        }

        return Padding(
          padding: const EdgeInsets.only(
              top: 40.0, bottom: 5.0, left: 80.0, right: 80.0),
          // Increased top to 40, adjusted sides
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Picture
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.grey[300],
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: user.profilePicture.isNotEmpty
                        ? user.profilePicture
                        : '',
                    placeholder: (context, url) => const CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.grey,
                    ),
                    errorWidget: (context, url, error) => const CircleAvatar(
                      radius: 40,
                      backgroundImage:
                          AssetImage('assets/images/default_profile.png'),
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              // User Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${user.firstName} ${user.lastName}',
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w800,
                        color: Colors.blueGrey,
                        fontSize: 20,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 5),
                    Tooltip(
                      message: tooltipText,
                      textStyle: GoogleFonts.roboto(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey[800],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      preferBelow: true,
                      padding: const EdgeInsets.all(8),
                      child: Text.rich(
                        TextSpan(
                          text: 'Teaches: ',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                          children: [
                            if (classesTaught.isNotEmpty) ...[
                              TextSpan(
                                text:
                                    classesTaught.length <= maxDisplayedClasses
                                        ? classesTaught.join(', ')
                                        : classesTaught
                                            .take(maxDisplayedClasses)
                                            .join(', '),
                              ),
                              if (classesTaught.length > maxDisplayedClasses)
                                TextSpan(
                                  text:
                                      ' +${classesTaught.length - maxDisplayedClasses} more',
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.blueGrey,
                                  ),
                                ),
                            ] else
                              const TextSpan(text: 'None'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'February Classes: 13',
                      // Replace with dynamic count if needed
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              // Admin Quick Links Section
              const AdminQuickLinks(),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}
