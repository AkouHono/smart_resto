import 'package:flutter/widgets.dart';

/// Turned off in tests (see test/flutter_test_config.dart): a looping animation never settles.
bool motionLoopEnabled = true;

/// Looping decorative animations run unless disabled for tests or by the
/// "reduce motion" accessibility setting of the device.
bool loopsAllowed(BuildContext context) =>
    motionLoopEnabled && !MediaQuery.disableAnimationsOf(context);

/// Fades and slides its child in when it first appears; `order` staggers siblings.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const step = 140;
    final total = 600 + order * step;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(order * step / total, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, 28 * (1 - value)), child: child),
      ),
      child: child,
    );
  }
}
