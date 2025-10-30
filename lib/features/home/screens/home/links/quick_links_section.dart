// lib/features/home/widgets/quick_links_section.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/quick_link_model.dart';

class QuickLinksSection extends StatelessWidget {
  final List<QuickLink> quickLinks;
  final Function onItemTapped;
  final bool isMobile;

  const QuickLinksSection({
    Key? key,
    required this.quickLinks,
    required this.onItemTapped,
    required this.isMobile,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 60, top: 20),
          child: Column(
            children: quickLinks.map((link) {
              return ListTile(
                leading: HugeIcon(
                  size: 20,
                  icon: link.icon,
                  color: Colors.blueGrey,
                ),
                title: Text(
                  link.title,
                  style: GoogleFonts.roboto(
                    fontWeight: FontWeight.w600,
                    color: Colors.blueGrey,
                    fontSize: isMobile ? 14 : 14,
                  ),
                ),
                onTap: () async {
                  if (link.screenIndex != null) {
                    onItemTapped(link.screenIndex!);
                  } else if (link.url != null) {
                    final Uri uri = Uri.parse(link.url!);
                    try {
                      if (!await launchUrl(
                        uri,
                        mode: LaunchMode
                            .externalApplication, // Use externalApplication for mobile
                      )) {
                        throw 'Could not launch $uri';
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Could not launch ${link.url}: $e')),
                      );
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('No action defined for ${link.title}')),
                    );
                  }
                },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
