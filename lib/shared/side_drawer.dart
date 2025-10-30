// lib/shared/widgets/side_drawer.dart

import 'package:flutter/material.dart';

class SideDrawer extends StatelessWidget {
  final Widget child;
  final VoidCallback onClose;
  final double width;
  final bool alignRight;

  const SideDrawer({
    super.key,
    required this.child,
    required this.onClose,
    this.width = 320,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Material(
        elevation: 16,
        borderRadius: BorderRadius.only(
          topLeft: alignRight ? const Radius.circular(16) : Radius.zero,
          bottomLeft: alignRight ? const Radius.circular(16) : Radius.zero,
          topRight: !alignRight ? const Radius.circular(16) : Radius.zero,
          bottomRight: !alignRight ? const Radius.circular(16) : Radius.zero,
        ),
        child: Container(
          width: width,
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: alignRight ? const Radius.circular(16) : Radius.zero,
              bottomLeft: alignRight ? const Radius.circular(16) : Radius.zero,
              topRight: !alignRight ? const Radius.circular(16) : Radius.zero,
              bottomRight:
                  !alignRight ? const Radius.circular(16) : Radius.zero,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 20,
                spreadRadius: 5,
                offset: Offset(2, 0),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                        onPressed: onClose,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
