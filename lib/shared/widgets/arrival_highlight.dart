import 'package:flutter/material.dart';

/// Makes room for a row that has just appeared in a list and tints it for a moment.
///
/// [isNew] matters only when the widget is first shown: later rebuilds neither restart nor stop the animation.
class ArrivalHighlight extends StatefulWidget {
  const ArrivalHighlight({super.key, required this.isNew, required this.color, required this.borderRadius, required this.child});

  final bool isNew;
  final Color color;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  State<ArrivalHighlight> createState() => _ArrivalHighlightState();
}

class _ArrivalHighlightState extends State<ArrivalHighlight> with SingleTickerProviderStateMixin {
  static const _tintAlpha = 0.16;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
    value: widget.isNew ? 0 : 1,
  );
  late final _size = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.18, curve: Curves.easeOutCubic));
  late final _tint = Tween<double>(
    begin: _tintAlpha,
    end: 0,
  ).animate(CurvedAnimation(parent: _controller, curve: const Interval(0.45, 1, curve: Curves.easeOut)));

  @override
  void initState() {
    super.initState();
    if (widget.isNew) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = AnimatedBuilder(
      animation: _tint,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(color: widget.color.withValues(alpha: _tint.value), borderRadius: widget.borderRadius),
        child: child,
      ),
      child: widget.child,
    );

    // Without motion the tint alone still shows what is new.
    return SizeTransition(
      sizeFactor: MediaQuery.disableAnimationsOf(context) ? kAlwaysCompleteAnimation : _size,
      alignment: Alignment.topCenter,
      child: row,
    );
  }
}
