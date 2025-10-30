// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
//
// import 'help_articles_search.dart';
//
// // The animated Courtney bubble widget
// class CourtneyBubble extends StatelessWidget {
//   final String message;
//   final bool isMobile;
//   final bool wiggle;
//
//   const CourtneyBubble({
//     super.key,
//     required this.message,
//     required this.isMobile,
//     this.wiggle = false,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final animationDuration = wiggle ? 800 : 500;
//
//     return AnimatedSwitcher(
//       duration: Duration(milliseconds: animationDuration),
//       child: isMobile
//           ? Column(
//               key: const ValueKey('mobile'),
//               crossAxisAlignment: CrossAxisAlignment.center,
//               children: [
//                 const CourtneyImage(width: 80, height: 80),
//                 const SizedBox(height: 8),
//                 MessageBubble(message: message, isMobile: isMobile),
//               ],
//             )
//           : Row(
//               key: const ValueKey('desktop'),
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const CourtneyImage(width: 90, height: 90),
//                 const SizedBox(width: 30),
//                 Flexible(
//                   child: MessageBubble(message: message, isMobile: isMobile),
//                 ),
//               ],
//             ),
//     );
//   }
// }
//
// // Courtney image with animated switch
// class CourtneyImage extends ConsumerWidget {
//   final double width;
//   final double height;
//
//   const CourtneyImage({super.key, required this.width, required this.height});
//
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final imagePath = ref.watch(courtneyImageStateProvider);
//
//     return SizedBox(
//       width: width,
//       height: height,
//       child: AnimatedSwitcher(
//         duration: const Duration(milliseconds: 400),
//         child: Image.asset(
//           imagePath,
//           key: ValueKey(imagePath),
//           fit: BoxFit.contain,
//         ),
//       ),
//     );
//   }
// }
//
// // The message bubble widget
// class MessageBubble extends StatelessWidget {
//   final String message;
//   final bool isMobile;
//
//   const MessageBubble({
//     super.key,
//     required this.message,
//     required this.isMobile,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedSwitcher(
//       duration: const Duration(milliseconds: 400),
//       transitionBuilder: (child, animation) {
//         return FadeTransition(
//           opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
//           child: child,
//         );
//       },
//       child: Padding(
//         key: ValueKey(message),
//         padding: isMobile
//             ? const EdgeInsets.only(top: 5.0)
//             : const EdgeInsets.only(top: 30),
//         child: Container(
//           constraints: BoxConstraints(
//             maxWidth: isMobile
//                 ? MediaQuery.of(context).size.width * 0.8
//                 : 600, // dynamic max width
//           ),
//           decoration: BoxDecoration(
//             color: Colors.blue[50],
//             borderRadius: BorderRadius.circular(12),
//           ),
//           padding: const EdgeInsets.all(12),
//           child: Text(
//             message,
//             style: TextStyle(
//               fontSize: isMobile ? 14 : 14,
//               color: Colors.blueGrey[800],
//               fontWeight: FontWeight.w500,
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ),
//       ),
//     );
//   }
// }
