import 'package:material_ui/material_ui.dart';

/// Motion design system for CashFlow.
///
/// Centralizes durations, easing curves and staggered-delay helpers so every
/// animation in the app feels consistent. Respects the platform
/// `disableAnimations` setting — when animations are disabled, durations
/// collapse to zero so the UI stays instant.
class AppMotion {
  AppMotion._();

  // ━━━━━━━━━━━━━━━━━━━ Durations ━━━━━━━━━━━━━━━━━━━

  /// Micro-interaction (button press, toggle, ripple).
  static const Duration fast = Duration(milliseconds: 120);

  /// Standard state change (show/hide, expand/collapse).
  static const Duration normal = Duration(milliseconds: 260);

  /// Entrance / page transitions and larger motions.
  static const Duration slow = Duration(milliseconds: 420);

  /// Gentle looping ambience (breathing glow, floating illustration).
  static const Duration gentle = Duration(milliseconds: 1600);

  // ━━━━━━━━━━━━━━━━━━━ Easing ━━━━━━━━━━━━━━━━━━━

  /// Snappy, decelerating — good for scale/fade entrances.
  static const Curve easeOut = Curves.easeOut;

  /// Gentle back-and-forth — good for buttons / small bounces.
  static const Curve bounceOut = Curves.easeOutBack;

  /// Smooth symmetrical — good for page transitions.
  static const Curve smooth = Curves.easeInOutCubic;

  /// Elastic — good for playful micro-interactions.
  static const Curve elastic = Curves.elasticOut;

  /// Returns [duration], or [Duration.zero] when animations are disabled by
  /// the platform or the app-wide Reduce motion preference.
  static Duration of(BuildContext context, Duration duration) {
    final reduceMotion = MotionScope.maybeOf(context)?.reduceMotion ?? false;
    if (reduceMotion || MediaQuery.of(context).disableAnimations) {
      return Duration.zero;
    }
    return duration;
  }

  // ━━━━━━━━━━━━━━━━━━ Staggered list delays ━━━━━━━━━━━━━━━━━━

  /// Delay for the [index]-th item in a staggered entrance list.
  static Duration stagger(
    int index, {
    Duration base = const Duration(milliseconds: 80),
  }) {
    return Duration(milliseconds: base.inMilliseconds * index);
  }
}

/// Provides the user's Reduce motion preference to the widget tree.
///
/// Placed above the navigator by `MaterialApp.builder` so every screen and
/// route transition can collapse motion through [AppMotion.of].
class MotionScope extends InheritedWidget {
  const MotionScope({
    super.key,
    required this.reduceMotion,
    required super.child,
  });

  final bool reduceMotion;

  static MotionScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MotionScope>();
  }

  @override
  bool updateShouldNotify(MotionScope oldWidget) {
    return reduceMotion != oldWidget.reduceMotion;
  }
}
