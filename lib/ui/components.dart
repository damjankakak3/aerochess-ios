import 'package:flutter/material.dart';

/// Pulsing rings while searching, like in Nearby Share.
class PulseRadar extends StatefulWidget {
  const PulseRadar({
    super.key,
    this.size = 200,
    this.color = const Color(0xFF8AB4F8),
    this.child,
  });

  final double size;
  final Color color;
  final Widget? child;

  @override
  State<PulseRadar> createState() => _PulseRadarState();
}

class _PulseRadarState extends State<PulseRadar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    _pulse.repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => CustomPaint(
          painter: _PulseRadarPainter(
            progress: reduceMotion ? 0.0 : _pulse.value,
            color: widget.color,
          ),
          child: child,
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

class _PulseRadarPainter extends CustomPainter {
  const _PulseRadarPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;

    for (final offset in [0.0, 1 / 3, 2 / 3]) {
      final t = (progress + offset) % 1.0;
      final ring = Paint()
        ..color = color.withValues(alpha: 0.35 * (1 - t))
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(center, 12 + (radius - 12) * t, ring);
    }

    final dot = Paint()..color = color.withValues(alpha: 0.9);
    canvas.drawCircle(center, 3, dot);
  }

  @override
  bool shouldRepaint(covariant _PulseRadarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Marks whose turn it is.
class PulseDot extends StatefulWidget {
  const PulseDot({
    super.key,
    this.color = const Color(0xFF8AB4F8),
    this.size = 10,
    this.active = true,
  });

  final Color color;
  final double size;
  final bool active;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.active && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = reduceMotion ? 0.0 : _pulse.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: widget.active
                ? [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.4 * (1 - t)),
                      blurRadius: 4 + 8 * t,
                      spreadRadius: 1 + 3 * t,
                    ),
                  ]
                : null,
          ),
        );
      },
    );
  }
}
