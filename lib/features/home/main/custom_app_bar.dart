// lib/features/home/widgets/custom_app_bar.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shimmer/shimmer.dart';

import '../../../notification_system/providers/notifications_provider.dart';
import '../../../shared/widgets/pulsing_badge.dart';

class CustomAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final Function onHomePressed;
  final Function onMenuPressed;
  final Function onFeedbackPressed;
  final Function onNotificationsPressed;
  final bool isMobile;

  const CustomAppBar({
    Key? key,
    required this.onHomePressed,
    required this.onMenuPressed,
    required this.onFeedbackPressed,
    required this.onNotificationsPressed,
    required this.isMobile,
  }) : super(key: key);

  @override
  Size get preferredSize =>
      isMobile ? const Size.fromHeight(60) : const Size.fromHeight(70);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blueGrey.shade700, // Darker blue-grey color
            const Color(0xFF78909C), // Light blue-grey tone
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Left side icons
            Expanded(
              flex: isMobile ? 2 : 5,
              child: Row(
                children: [
                  if (!isMobile)
                    Padding(
                      padding: const EdgeInsets.only(left: 20),
                      child: IconButton(
                        icon: const Icon(Icons.home,
                            color: Colors.white, size: 20),
                        onPressed: () => onHomePressed(),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: IconButton(
                      icon: const HugeIcon(
                        size: 20,
                        icon: HugeIcons.strokeRoundedMenu01,
                        color: Colors.white,
                      ),
                      onPressed: () => onMenuPressed(),
                    ),
                  ),
                ],
              ),
            ),
            // Center logo
            Expanded(
              flex: 3,
              child: Center(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => onHomePressed(),
                    child: SvgPicture.asset(
                      'assets/images/ch_logo_only.svg',
                      semanticsLabel: 'CH Connect Logo',
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                      height: isMobile ? 30 : 30,
                      placeholderBuilder: (BuildContext context) {
                        return Shimmer.fromColors(
                          baseColor: Colors.blueGrey.shade500,
                          // darker, closer to your gradient dark end
                          highlightColor: Colors.blueGrey.shade400,
                          // a slight lift to simulate light reflection
                          child: Container(
                            height: isMobile ? 20 : 20,
                            width: isMobile ? 20 : 20,
                            decoration: BoxDecoration(
                              color: Colors.blueGrey[200],
                              borderRadius: BorderRadius.circular(40),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            // Right side widgets
            Expanded(
              flex: isMobile ? 2 : 5,
              child: Padding(
                padding: const EdgeInsets.only(right: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isMobile && isMobile)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Center(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 500),
                              child: TextField(
                                onSubmitted: (query) {
                                  // Handle search submission
                                  // Example: navigate to knowledgebase screen
                                },
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.search),
                                  hintText: 'Search Connect... (soon)',
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Submit Feedback Button
                    Tooltip(
                      message: "Submit Feedback",
                      child: IconButton(
                        icon: const Icon(Icons.help_outline,
                            color: Colors.white, size: 20),
                        onPressed: () => onFeedbackPressed(),
                      ),
                    ),
                    // Notifications Button
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => onNotificationsPressed(),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.notifications_none,
                              color: Colors.white,
                              size: 30,
                            ),
                            if (ref.watch(unreadNotificationsCountProvider) > 0)
                              Positioned(
                                right: 4,
                                top: -2,
                                child: PulsingBadge(
                                  count: ref
                                      .watch(unreadNotificationsCountProvider),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
