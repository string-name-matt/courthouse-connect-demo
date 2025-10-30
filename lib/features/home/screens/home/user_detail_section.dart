import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../models/user_model.dart';
import '../../../../utils/utils.dart';
import '../../widgets/recent_visits_widget.dart';

class UserDetailsSection extends ConsumerWidget {
  final UserModel userData;
  final Function(int)? onVisitTapped;

  const UserDetailsSection({
    Key? key,
    required this.userData,
    this.onVisitTapped,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1550),
        // Constrain content width
        child: Padding(
          padding: isMobile(context)
              ? const EdgeInsets.symmetric(vertical: 5.0, horizontal: 5.0)
              : const EdgeInsets.symmetric(vertical: 10.0, horizontal: 10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Picture
              CircleAvatar(
                radius: isMobile(context) ? 40 : 50,
                backgroundColor: Colors.grey[300],
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: (userData.profilePicture.isNotEmpty)
                        ? userData.profilePicture
                        : '',
                    placeholder: (context, url) => CircleAvatar(
                      radius: isMobile(context) ? 30 : 50,
                      backgroundColor: Colors.grey[300],
                    ),
                    errorWidget: (context, url, error) => CircleAvatar(
                      radius: isMobile(context) ? 30 : 50,
                      backgroundImage:
                          const AssetImage('assets/images/default_profile.png'),
                    ),
                    imageBuilder: (context, imageProvider) => Container(
                      width: (isMobile(context) ? 40 : 50) * 2,
                      height: (isMobile(context) ? 40 : 50) * 2,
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

              const SizedBox(width: 20),

              // User Details
              Expanded(
                flex: isMobile(context) ? 1 : 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeletonizer(
                      enabled: userData.firstName.isEmpty,
                      child: Text(
                        '${userData.firstName} ${userData.lastName}',
                        style: GoogleFonts.roboto(
                          fontWeight: FontWeight.w800,
                          color: Colors.blueGrey,
                          fontSize: isMobile(context) ? 19 : 22,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    Skeletonizer(
                      enabled: userData.jobTitle.isEmpty,
                      child: Text(
                        userData.jobTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    // Show recent visits under details on mobile only
                    if (isMobile(context) && onVisitTapped != null) ...[
                      const SizedBox(height: 12),
                      RecentVisitsWidget(
                        onVisitTapped: onVisitTapped!,
                      ),
                    ],
                  ],
                ),
              ),

              // Recent visits on the right side for desktop
              if (!isMobile(context) && onVisitTapped != null) ...[
                const SizedBox(width: 20),
                Expanded(
                  flex: 1,
                  child: RecentVisitsWidget(
                    onVisitTapped: onVisitTapped!,
                  ),
                ),
              ],
            ],
          )
              .animate()
              .fadeIn(duration: 900.ms)
              .slide(begin: const Offset(0, -0.1), duration: 300.ms),
        ),
      ),
    );
  }
}
