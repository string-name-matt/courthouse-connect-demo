import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/user_model.dart';
import '../../../utils/utils.dart';
import '../../home/screens/profile/profile_screen.dart';

class EmployeeCard extends StatefulWidget {
  final UserModel employee;

  const EmployeeCard({Key? key, required this.employee}) : super(key: key);

  @override
  _EmployeeCardState createState() => _EmployeeCardState();
}

class _EmployeeCardState extends State<EmployeeCard> {
  bool _isHovered = false;

  // Determine if the platform supports hover
  bool get isHoverSupported {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return true;
      default:
        return false;
    }
  }

  // Helper function to encode query parameters
  String? encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );

    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch phone call to: $phoneNumber')),
      );
    }
  }

  // Helper function to send an email
  Future<void> _sendEmail(String emailAddress) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: emailAddress,
      query: encodeQueryParameters(<String, String>{
        'subject': 'Hello from Employee Directory',
        // You can add more query parameters like 'body' if needed
      }),
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'This email will launch once I finish the feature: $emailAddress')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Adjust font sizes and paddings based on device type
    double fontSizeName = isMobile(context) ? 16 : 18;
    double fontSizeTitle = isMobile(context) ? 14 : 16;
    double avatarRadius = isMobile(context) ? 40 : 30;
    double verticalPadding = isMobile(context) ? 12.0 : 16.0;
    double horizontalPadding = isMobile(context) ? 8.0 : 12.0;

    Widget cardContent = GestureDetector(
      onTap: () {
        // Open modal bottom sheet
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(40.0)),
          ),
          builder: (context) {
            return DraggableScrollableSheet(
              expand: false,
              maxChildSize: 0.9,
              initialChildSize: 0.9,
              minChildSize: 0.7,
              builder: (context, scrollController) {
                return ProfileScreen(
                  isModal: true,
                  scrollController: scrollController,
                  userData: widget.employee, // Pass the employee data
                );
              },
            );
          },
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: _isHovered ? Colors.blueGrey[10] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isHovered ? Colors.blueGrey.shade200 : Colors.grey.shade200,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: Colors.blueGrey.withValues(alpha: 0.2),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: const Offset(0, 2), // changes position of shadow
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.2),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        transform: _isHovered
            ? (Matrix4.identity()..scale(1.02)) // Slight scale up on hover
            : Matrix4.identity(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: verticalPadding,
            horizontal: horizontalPadding,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Profile Picture
              CircleAvatar(
                radius: avatarRadius,
                backgroundColor: Colors.grey.shade200,
                // Fallback color for the circle
                child: widget.employee.profilePicture.isNotEmpty
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: widget.employee.profilePicture,
                          fit: BoxFit.cover,
                          width: avatarRadius * 2,
                          height: avatarRadius * 2,
                          placeholder: (context, url) => CircleAvatar(
                            radius: avatarRadius,
                            backgroundColor: Colors.grey.shade300,
                            child: const Icon(
                              Icons.person,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                          errorWidget: (context, url, error) => CircleAvatar(
                            radius: avatarRadius,
                            backgroundColor: Colors.grey.shade300,
                            child: const Icon(
                              Icons.person,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.grey,
                      ),
              ),

              const SizedBox(height: 8.0),
              // Employee Name
              Text(
                '${widget.employee.firstName} ${widget.employee.lastName}',
                style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey[800],
                  fontSize: fontSizeName,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              // Job Title
              const SizedBox(height: 4.0),
              Text(
                widget.employee.jobTitle.isNotEmpty
                    ? widget.employee.jobTitle
                    : 'No job title available',
                style: GoogleFonts.roboto(
                  fontSize: fontSizeTitle,
                  color: Colors.blueGrey[600],
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
              const SizedBox(height: 8.0),
              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Call Button
                  // Tooltip(
                  //   message: "Call",
                  //   child: IconButton(
                  //     icon: const Icon(Icons.phone, color: Colors.green),
                  //     onPressed: () {
                  //       final phoneNumber = widget.employee.phoneNumber;
                  //       if (phoneNumber.isNotEmpty) {
                  //         _makePhoneCall(phoneNumber);
                  //       } else {
                  //         ScaffoldMessenger.of(context).showSnackBar(
                  //           const SnackBar(content: Text('Do we want employees to make calls to anyone?')),
                  //         );
                  //       }
                  //     },
                  //   ),
                  // ),
                  // Email Button
                  Tooltip(
                    message: "Send Email",
                    child: IconButton(
                      icon: const Icon(Icons.email, color: Colors.blue),
                      onPressed: () {
                        final emailAddress = widget.employee.email;
                        if (emailAddress.isNotEmpty) {
                          _sendEmail(emailAddress);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Email address not available')),
                          );
                        }
                      },
                    ),
                  ),
                  // Elevate Phone Button - only show if employee has elevate phone
                  if (widget.employee.elevatePhone != null &&
                      widget.employee.elevatePhone!.isNotEmpty)
                    Tooltip(
                      message: "Call Elevate Phone",
                      child: IconButton(
                        icon: const Icon(Icons.phone, color: Colors.green),
                        onPressed: () {
                          _makePhoneCall(widget.employee.elevatePhone!);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (isHoverSupported) {
      return MouseRegion(
        onEnter: (_) {
          setState(() {
            _isHovered = true;
          });
        },
        onExit: (_) {
          setState(() {
            _isHovered = false;
          });
        },
        cursor: SystemMouseCursors.click,
        child: cardContent,
      );
    } else {
      return cardContent;
    }
  }
}
