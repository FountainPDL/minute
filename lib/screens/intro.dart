import 'dart:async';

import 'package:flutter/material.dart';

/// Short branded opening, shown on first launch only. Tap to skip.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), widget.onDone);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _anim.value = 1;
    } else {
      _anim.forward();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _timer?.cancel();
          widget.onDone();
        },
        child: Center(
          child: FadeTransition(
            opacity: _anim,
            child: ScaleTransition(
              scale: Tween(begin: 0.85, end: 1.0).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/brand/ministry.png', width: 180),
                const Text('MINUTE', style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: 6)),
                const Text('Small problems. Instant solutions.', style: white),
                const SizedBox(height: 32),
                const Text("A FountainPDL's Ministry product", style: TextStyle(color: Color(0xFFBFC3CC))),
                const Text('One Source. Infinite Possibilities.', style: TextStyle(color: Color(0xFFA879FF))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
