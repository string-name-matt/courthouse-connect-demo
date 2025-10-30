// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
//
// import 'help_articles_search.dart';
//
// class CourtneyImage extends ConsumerWidget {
//   final double width;
//   final double height;
//
//   const CourtneyImage({
//     super.key,
//     required this.width,
//     required this.height,
//   });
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
