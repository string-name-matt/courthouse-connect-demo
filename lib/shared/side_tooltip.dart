import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class SideTooltip extends StatefulWidget {
  final String message;
  final Widget child;
  final double horizontalOffset;
  final double verticalOffset;
  final Duration showDuration;

  const SideTooltip({
    super.key,
    required this.message,
    required this.child,
    this.horizontalOffset = 10,
    this.verticalOffset = 0,
    this.showDuration = const Duration(seconds: 30),
  });

  @override
  State<SideTooltip> createState() => _SideTooltipState();
}

class _SideTooltipState extends State<SideTooltip> {
  OverlayEntry? _overlay;
  bool _tooltipVisible = false;

  void _showTooltip(PointerEnterEvent event) {
    if (_tooltipVisible) return;

    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);

    _overlay = OverlayEntry(
      builder: (context) => Positioned(
        left: offset.dx + renderBox.size.width + widget.horizontalOffset,
        top: offset.dy + widget.verticalOffset,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blueGrey.withOpacity(0.85),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              widget.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlay!);
    _tooltipVisible = true;

    Future.delayed(widget.showDuration, () {
      _hideTooltip();
    });
  }

  void _hideTooltip([PointerExitEvent? event]) {
    _overlay?.remove();
    _overlay = null;
    _tooltipVisible = false;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _showTooltip,
      onExit: _hideTooltip,
      child: widget.child,
    );
  }
}
