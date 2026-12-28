import 'package:flutter/material.dart';

import '../ui/brand_mark.dart';

/// Launch animation. Shows [next] when the mark is done.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  final Widget next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _leaving = false;

  Future<void> _onBuilt() async {
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted || _leaving) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 520),
      pageBuilder: (_, __, ___) => widget.next,
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Hero(
          tag: brandMarkHeroTag,
          child: BrandMark(
            size: 104,
            motion: BrandMarkMotion.build,
            onBuilt: _onBuilt,
          ),
        ),
      ),
    );
  }
}
