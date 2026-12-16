import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/settings.dart';

/// Shows the RePass Cloud intro over [child] the first time the app is
/// opened, and never again once it has been seen or skipped. The app starts
/// underneath, so the intro adds no waiting of its own.
class IntroGate extends StatefulWidget {
  const IntroGate({
    super.key,
    required this.settings,
    this.enabled = true,
    required this.child,
  });

  /// Already loaded, so the intro is the first thing drawn.
  final SettingsController settings;

  /// Off in the demo, which forgets its settings and so would always show it.
  final bool enabled;
  final Widget child;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {
  late bool _showing = widget.enabled && !widget.settings.value.introSeen;

  void _done() {
    if (!_showing) return;
    setState(() => _showing = false);
    final settings = widget.settings;
    settings.update(settings.value.copyWith(introSeen: true));
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: _showing,
          child: ExcludeSemantics(excluding: _showing, child: widget.child),
        ),
        if (_showing) IntroScreen(onDone: _done),
      ],
    ),
  );
}

/// The publisher intro, as in RePass Cloud's other apps: the mark slides
/// aside to reveal the full logo, then it all fades to the app. A tap skips
/// it. With reduced motion the logo only fades.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  static const ink = Color(0xFF18141F);
  static const logo = AssetImage('assets/brand/repasscloud-logo-white.png');
  static const mark = AssetImage('assets/brand/repasscloud-mark.png');

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  static const _fadeOutAt = 0.82;

  // "preserve": reduced motion would otherwise cut it to a brief flash.
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _animation.addStatusListener((status) {
      if (status.isCompleted) widget.onDone();
    });
    _animation.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(IntroScreen.logo, context);
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  void _skip() {
    if (_animation.value < _fadeOutAt) _animation.forward(from: _fadeOutAt);
  }

  double _at(double begin, double end, Curve curve) =>
      Interval(begin, end, curve: curve).transform(_animation.value);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final width = (MediaQuery.sizeOf(context).width * 0.72).clamp(220.0, 460.0);
    // The mark is the left 512/2838 of the logo.
    final markInLogo = width * 512 / 2838;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Semantics(
        label: 'RePass Cloud',
        image: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _skip,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, _) {
              final move = _at(0.12, 0.42, Curves.easeInOutCubic);
              final size = 130 + (markInLogo - 130) * move;
              final logo = still
                  ? _at(0, 0.15, Curves.easeOut)
                  : _at(0.32, 0.5, Curves.easeOut);
              return Opacity(
                opacity: 1 - _at(_fadeOutAt, 1, Curves.easeIn),
                child: ColoredBox(
                  color: IntroScreen.ink,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(
                        opacity: logo,
                        child: Image(image: IntroScreen.logo, width: width),
                      ),
                      if (!still && logo < 1)
                        Transform.translate(
                          offset: Offset((markInLogo - width) / 2 * move, 0),
                          child: Opacity(
                            opacity: _at(0, 0.08, Curves.easeOut),
                            child: Image(
                              image: IntroScreen.mark,
                              width: size,
                              height: size,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
