import 'package:flutter/material.dart';

/// Builds a "speech bubble" style row with Courtney's image + painted bubble
Widget _buildCourtneyBubble(BuildContext context, String message, bool isMobile,
    {bool wiggle = false}) {
  final animationDuration = wiggle ? 800 : 500;

  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildCourtneyImage(isMobile ? 60 : 80, isMobile ? 60 : 80),
      const SizedBox(width: 8),
      AnimatedSwitcher(
        duration: Duration(milliseconds: animationDuration),
        transitionBuilder: (Widget child, Animation<double> animation) {
          final baseAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          );
          final slideAnimation = Tween<Offset>(
            begin: Offset(wiggle ? 0.05 : -0.2, 0),
            end: Offset.zero,
          ).animate(baseAnimation);

          return SlideTransition(
            position: slideAnimation,
            child: FadeTransition(
              opacity: baseAnimation,
              child: child,
            ),
          );
        },
        child: Container(
          key: ValueKey(message),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(12),
          child: Text(
            message,
            style: TextStyle(
              fontSize: isMobile ? 14 : 18,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    ],
  );
}

/// A Custom Painter that draws a speech bubble with corner radius + arrow
class _SpeechBubblePainter extends CustomPainter {
  final Color bubbleColor;
  final double cornerRadius;
  final double arrowSize;

  _SpeechBubblePainter({
    required this.bubbleColor,
    required this.cornerRadius,
    required this.arrowSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = bubbleColor;
    final path = Path();

    final arrowHalf = arrowSize / 2;
    final radius = cornerRadius;

    // Start at top-left, but offset for arrow
    path.moveTo(arrowSize, 0);

    // Top edge
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);

    // Right edge
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(
        size.width, size.height, size.width - radius, size.height);

    // Bottom edge
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);

    // Left edge
    path.lineTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);

    path.close();

    // main bubble
    canvas.drawPath(path, paint);

    // arrow path
    final arrowPath = Path();
    arrowPath.moveTo(0, arrowHalf);
    arrowPath.lineTo(-arrowSize, arrowHalf * 2);
    arrowPath.lineTo(-arrowSize, 0);
    arrowPath.close();

    // shift arrow near top-left
    final arrowMatrix = Matrix4.identity();
    arrowMatrix.translate(arrowSize, arrowHalf);
    canvas.save();
    canvas.transform(arrowMatrix.storage);

    canvas.drawPath(arrowPath, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

Widget _buildCourtneyImage(double width, double height) {
  return SizedBox(
    width: width,
    height: height,
    child: Image.asset(
      'assets/images/courtney_question.png',
      fit: BoxFit.contain,
    ),
  );
}
