import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CourtneyMoreInfoDialog extends StatefulWidget {
  final String requestId;
  final String room;
  final String club;
  final void Function(String note) onSubmit;

  const CourtneyMoreInfoDialog({
    super.key,
    required this.requestId,
    required this.room,
    required this.club,
    required this.onSubmit,
  });

  @override
  State<CourtneyMoreInfoDialog> createState() => _CourtneyMoreInfoDialogState();
}

class _CourtneyMoreInfoDialogState extends State<CourtneyMoreInfoDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/courtney_solution_small.png',
              height: 100,
            ),
            const SizedBox(height: 12),
            Text(
              "Hey! Can you help us out?",
              style: GoogleFonts.roboto(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey[900],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Maintenance needs more detail about your request for ${widget.room} at ${widget.club}.",
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(
                fontSize: 15,
                color: Colors.blueGrey[800],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Add details here...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading
                  ? null
                  : () async {
                      final text = _controller.text.trim();
                      if (text.isEmpty) return;

                      setState(() => _loading = true);
                      widget.onSubmit(text);
                      if (context.mounted) Navigator.pop(context);
                    },
              child: _loading
                  ? const CircularProgressIndicator()
                  : const Text("Submit"),
            ),
          ],
        ),
      ),
    );
  }
}
