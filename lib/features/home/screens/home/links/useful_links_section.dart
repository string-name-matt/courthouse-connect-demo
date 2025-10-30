import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../utils/utils.dart';

class UsefulLinksSection extends StatelessWidget {
  const UsefulLinksSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isLoading = false; // Change to `true` to enable skeleton loading

    return Stack(
      children: [
        // Background Image (Covers Entire Section)
        Positioned.fill(
          child: Opacity(
            opacity: 0.5,
            child: Image.asset(
              'assets/images/links_background.png',
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.3),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1550),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0),
              child: Column(
                crossAxisAlignment: isMobile(context)
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  // Header Section
                  Padding(
                    padding: const EdgeInsets.only(
                        top: 60.0, bottom: 10.0, left: 20, right: 20),
                    child: Skeletonizer(
                      enabled: isLoading,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'YOUR ',
                              style: TextStyle(
                                fontWeight: FontWeight.normal,
                                color: Colors.black,
                                fontSize: isMobile(context) ? 18 : 20,
                              ),
                            ),
                            TextSpan(
                              text: 'LINKS',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                fontSize: isMobile(context) ? 18 : 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 20, right: 20),
                    child: Skeletonizer(
                      enabled: isLoading,
                      child: const Divider(
                        thickness: 1.2,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Links Buttons Section
                  Center(
                    child: Wrap(
                      spacing: 60.0,
                      runSpacing: isMobile(context) ? 40.0 : 60.0,
                      alignment: isMobile(context)
                          ? WrapAlignment.center
                          : WrapAlignment.start,
                      children: isLoading
                          ? List.generate(
                              5, // Number of skeleton buttons
                              (index) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Container(
                                  height: 70,
                                  width: isMobile(context) ? 200 : 230,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                              ),
                            )
                          : [
                              _buildLinkButton(
                                  context,
                                  'assets/images/isolved_logo.svg',
                                  'https://identity.myisolved.com/Account/Login'),
                              _buildLinkButton(
                                  context,
                                  'assets/images/motionvibe_logo.svg',
                                  'https://motionvibe.com/'),
                              _buildLinkButton(
                                  context,
                                  'assets/images/instructor_portal_logo.svg',
                                  'https://employees.courthousefit.com/instructor-portal/'),
                              _buildLinkButton(
                                  context,
                                  'assets/images/group_fitness_logo.svg',
                                  'https://courthousefit.com/class-schedules/'),
                              _buildLinkButton(
                                  context,
                                  'assets/images/employee_store_logo.svg',
                                  'https://www.courthouseemployeestore.com/'),
                            ],
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Helper method to build each link button (Supports PNG & SVG)
  Widget _buildLinkButton(BuildContext context, String assetPath, String url) {
    bool isSvg = assetPath.toLowerCase().endsWith('.svg');

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30.0),
        ),
        elevation: 4,
        fixedSize: isMobile(context)
            ? const Size(200, 70)
            : const Size(230, 70), // Fixed button size
      ),
      onPressed: () async {
        final Uri uri = Uri.parse(url);
        try {
          await launchUrl(
            uri,
            mode: LaunchMode.platformDefault,
            webOnlyWindowName: '_blank',
          );
        } catch (e) {
          print('Could not launch $url: $e');
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120, // Adjust width as needed
            height: 120, // Adjust height to match button
            child: isSvg
                ? SvgPicture.asset(assetPath, fit: BoxFit.contain)
                : Image.asset(assetPath, fit: BoxFit.fitWidth),
          ),
        ],
      ),
    );
  }
}
