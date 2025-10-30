import 'package:flutter/material.dart';

class AnimatedOverlayDrawer extends StatefulWidget {
  final double width;
  final bool alignRight;
  final Widget child;
  final VoidCallback onClose;

  const AnimatedOverlayDrawer({
    Key? key,
    required this.child,
    required this.onClose,
    this.width = 320,
    this.alignRight = false,
  }) : super(key: key);

  @override
  _AnimatedOverlayDrawerState createState() => _AnimatedOverlayDrawerState();
}

class _AnimatedOverlayDrawerState extends State<AnimatedOverlayDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));

    final curved = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    _slideAnimation = Tween<double>(
      begin: widget.alignRight ? widget.width : -widget.width,
      end: 0,
    ).animate(curved);

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(curved);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: AnimatedBuilder(
        animation: _slideAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_slideAnimation.value, 0),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
