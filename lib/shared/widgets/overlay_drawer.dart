import 'package:flutter/material.dart';

import '../side_drawer.dart';
import 'animated_overlay_drawer.dart';

OverlayEntry? _currentDrawerEntry;

void showOverlayDrawer({
  required BuildContext context,
  required Widget child,
  double width = 320,
  bool alignRight = false,
}) {
  closeOverlayDrawer(); // Remove any existing drawer

  _currentDrawerEntry = OverlayEntry(
    builder: (_) => SafeArea(
      child: Stack(
        children: [
          // Transparent barrier (taps here won't auto-close the dialog)
          GestureDetector(
            onTap: () {},
            // Do nothing so that tapping outside doesn't dismiss your dialog
            child: Container(color: Colors.transparent),
          ),
          Align(
            alignment:
                alignRight ? Alignment.centerRight : Alignment.centerLeft,
            child: AnimatedOverlayDrawer(
              width: width,
              alignRight: alignRight,
              onClose: closeOverlayDrawer,
              // Wrap your SideDrawer inside the animation
              child: SideDrawer(
                width: width,
                alignRight: alignRight,
                onClose: closeOverlayDrawer,
                child: child,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Overlay.of(context, rootOverlay: true).insert(_currentDrawerEntry!);
}

void closeOverlayDrawer() {
  _currentDrawerEntry?.remove();
  _currentDrawerEntry = null;
}
