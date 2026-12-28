import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Size classes used across the app. A device counts as a tablet when its
/// shortest side is at least 600dp (Material's medium window class).
class Responsive {
  Responsive._();

  static const double tabletShortestSide = 600;

  /// Width at which two panes fit side by side comfortably.
  static const double twoPaneWidth = 840;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide;

  static bool isTwoPane(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= twoPaneWidth;
}

/// Keeps [child] from stretching across a whole tablet.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Phones stay in portrait; tablets may rotate freely. Re-evaluated when the
/// window changes size (foldables, split screen).
class OrientationPolicy extends StatefulWidget {
  const OrientationPolicy({super.key, required this.child});

  final Widget child;

  @override
  State<OrientationPolicy> createState() => _OrientationPolicyState();
}

class _OrientationPolicyState extends State<OrientationPolicy> {
  bool? _appliedTablet;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tablet = Responsive.isTablet(context);
    if (tablet == _appliedTablet) return;
    _appliedTablet = tablet;
    SystemChrome.setPreferredOrientations(
      tablet
          ? const <DeviceOrientation>[]
          : const [DeviceOrientation.portraitUp],
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
