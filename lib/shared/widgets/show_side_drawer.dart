import 'package:flutter/material.dart';

import '../side_drawer.dart';

Future<void> showSideDrawer({
  required BuildContext context,
  required Widget child,
  double width = 320,
  bool alignRight = false,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Side Drawer',
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, anim1, anim2) {
      return SafeArea(
        child: Stack(
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(color: Colors.black54),
            ),
            AnimatedBuilder(
              animation: anim1,
              builder: (context, _) {
                final offset = (1.0 - anim1.value) * width;
                return Transform.translate(
                  offset: Offset(alignRight ? offset : -offset, 0),
                  child: SideDrawer(
                    width: width,
                    alignRight: alignRight,
                    onClose: () => Navigator.of(context).pop(),
                    child: child,
                  ),
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
