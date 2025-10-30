import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RequestPreviewCard extends StatelessWidget {
  final Map<String, dynamic> request;

  const RequestPreviewCard({
    super.key,
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    // Extract data from responses
    final responses = request['responses'] ?? {};
    final club = responses['0'] ?? 'Unknown';
    final room = responses['2'] ?? 'Unknown';
    final issue = responses['1'] ?? 'N/A';

    // Check if there is an image available (key '3' for example)
    String? imageUrl;
    final rawImage = responses['3'];
    if (rawImage is List && rawImage.isNotEmpty) {
      final first = rawImage.first.toString();
      if (first.startsWith('http')) {
        imageUrl = first;
      }
    } else if (rawImage is String && rawImage.startsWith('http')) {
      imageUrl = rawImage;
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'REQUEST PREVIEW',
              style: GoogleFonts.roboto(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.blueGrey[900],
              ),
            ),
            const SizedBox(height: 8),
            Divider(color: Colors.blueGrey[200], thickness: 1),
            const SizedBox(height: 16),
            // Image preview (if available)
            if (imageUrl != null) ...[
              CachedNetworkImage(
                imageUrl: imageUrl,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 150,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 150,
                  color: Colors.grey[300],
                  child: const Icon(Icons.error),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Club row
            _buildPreviewRow(
              title: 'Club',
              value: club,
              context: context,
            ),
            const SizedBox(height: 12),
            // Room row
            _buildPreviewRow(
              title: 'Room',
              value: room,
              context: context,
            ),
            const SizedBox(height: 12),
            // Issue row
            _buildPreviewRow(
              title: 'Issue',
              value: issue,
              context: context,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewRow({
    required String title,
    required String value,
    required BuildContext context,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title label
        Text(
          '$title: ',
          style: GoogleFonts.roboto(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.blueGrey[800],
          ),
        ),
        // Display value
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: Colors.blueGrey[700],
            ),
          ),
        ),
      ],
    );
  }
}
