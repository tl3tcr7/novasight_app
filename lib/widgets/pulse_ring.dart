import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PulseRing extends StatefulWidget {
  final double size;
  final Color? color;

  const PulseRing({super.key, this.size = 6, this.color});

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? AppTheme.primary;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return SizedBox(
            width: widget.size * 3,
            height: widget.size * 3,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: widget.size * 3 * _controller.value,
                  height: widget.size * 3 * _controller.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.withValues(alpha: 1 - _controller.value),
                  ),
                ),
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}