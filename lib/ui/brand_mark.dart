import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Shared by the splash screen and onboarding.
const brandMarkHeroTag = 'aerochess-brand-mark';

enum BrandMarkMotion {
  /// The launch animation, plays once.
  build,

  /// The two pieces swap squares every few seconds.
  takeTurns,

  still,
}

/// The app icon, drawn in code so it can move. Stays still when reduced
/// motion is on.
class BrandMark extends StatefulWidget {
  const BrandMark({
    super.key,
    this.size = 104,
    this.motion = BrandMarkMotion.still,
    this.onBuilt,
  });

  final double size;
  final BrandMarkMotion motion;

  /// Called once the [BrandMarkMotion.build] animation has finished.
  final VoidCallback? onBuilt;

  static const Duration buildDuration = Duration(milliseconds: 950);
  static const Duration turnPeriod = Duration(milliseconds: 3400);

  /// Share of [turnPeriod] spent moving; the rest is a pause.
  static const double _turnMoveShare = 0.26;

  @override
  State<BrandMark> createState() => _BrandMarkState();
}

class _BrandMarkState extends State<BrandMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  /// Completed swaps; even = dark piece top-right, odd = swapped.
  int _turns = 0;
  double _lastValue = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion || widget.motion == BrandMarkMotion.still) {
      _controller.value = 1;
      if (widget.motion == BrandMarkMotion.build) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => widget.onBuilt?.call());
      }
      return;
    }

    switch (widget.motion) {
      case BrandMarkMotion.build:
        _controller.duration = BrandMark.buildDuration;
        _controller.forward().whenComplete(() {
          if (mounted) widget.onBuilt?.call();
        });
      case BrandMarkMotion.takeTurns:
        _controller.duration = BrandMark.turnPeriod;
        _controller.addListener(_countTurns);
        // Start in the pause, so it does not move right away.
        _turns = 1;
        _controller.value = BrandMark._turnMoveShare;
        _lastValue = _controller.value;
        _controller.repeat();
      case BrandMarkMotion.still:
        break;
    }
  }

  void _countTurns() {
    if (_controller.value < _lastValue) _turns++;
    _lastValue = _controller.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'AeroChess',
      image: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final building = widget.motion == BrandMarkMotion.build;
            final turning = widget.motion == BrandMarkMotion.takeTurns &&
                _controller.isAnimating;
            double swap = 0;
            if (turning) {
              final move = (_controller.value / BrandMark._turnMoveShare)
                  .clamp(0.0, 1.0);
              swap = Curves.easeInOutCubic.transform(move);
            }
            return CustomPaint(
              painter: _BrandMarkPainter(
                build: building ? _controller.value : 1,
                swap: _turns.isOdd ? 1 + swap : swap,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.build, required this.swap});

  /// 0..1 progress of the build-up.
  final double build;

  /// Half-turns of the pieces around the centre; 1 = swapped.
  final double swap;

  static const _pieceDark = Color(0xFF111317);
  static const _pieceLight = Color(0xFFFFFFFF);

  double _phase(double start, double end) {
    final v = ((build - start) / (end - start)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(v);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 2; // one square
    final r = Radius.circular(size.width * 0.19); // outer corner radius

    // Clockwise from the top left.
    final squares = <(Rect, Color, RRect Function(Rect))>[
      (
        Rect.fromLTWH(0, 0, s, s),
        AppTheme.boardLight,
        (q) => RRect.fromRectAndCorners(q, topLeft: r),
      ),
      (
        Rect.fromLTWH(s, 0, s, s),
        AppTheme.boardDark,
        (q) => RRect.fromRectAndCorners(q, topRight: r),
      ),
      (
        Rect.fromLTWH(s, s, s, s),
        AppTheme.boardLight,
        (q) => RRect.fromRectAndCorners(q, bottomRight: r),
      ),
      (
        Rect.fromLTWH(0, s, s, s),
        AppTheme.boardDark,
        (q) => RRect.fromRectAndCorners(q, bottomLeft: r),
      ),
    ];

    for (var i = 0; i < squares.length; i++) {
      final p = _phase(i * 0.1, i * 0.1 + 0.45);
      if (p == 0) continue;
      final (rect, color, shape) = squares[i];
      final scale = 0.82 + 0.18 * p;
      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.scale(scale);
      canvas.translate(-rect.center.dx, -rect.center.dy);
      canvas.drawRRect(
          shape(rect), Paint()..color = color.withValues(alpha: p));
      canvas.restore();
    }

    // Both rotate around the centre and land on each other's square.
    final center = Offset(s, s);
    final pieceR = size.width * 0.1214;
    final reach = s * 0.5 * math.sqrt2;
    final moving = math.sin((swap % 1) * math.pi); // 0 at rest, 1 mid-move
    final pieces = [
      (-math.pi / 4, _pieceDark, 0.55), // starts top-right
      (3 * math.pi / 4, _pieceLight, 0.65), // starts bottom-left
    ];
    for (final (startAngle, color, start) in pieces) {
      final p = _phase(start, start + 0.35);
      if (p == 0) continue;
      final angle = startAngle + swap * math.pi;
      final drop = (1 - p) * -size.width * 0.06;
      final position = center +
          Offset(math.cos(angle), math.sin(angle)) * reach +
          Offset(0, drop);
      final radius = pieceR * math.max(0.0, 0.6 + 0.4 * p) * (1 + 0.1 * moving);
      if (moving > 0) {
        canvas.drawCircle(
          position.translate(0, size.width * 0.02 * moving),
          radius,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.25 * moving)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * moving),
        );
      }
      canvas.drawCircle(
          position, radius, Paint()..color = color.withValues(alpha: p));
    }
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter old) =>
      old.build != build || old.swap != swap;
}
