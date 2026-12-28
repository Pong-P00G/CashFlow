import 'package:material_ui/material_ui.dart';

import '../core/motion/app_motion.dart';

/// Fades and slides its child into view once, with a staggered delay based on
/// [index]. Items past [maxAnimatedItems] render immediately to avoid making
/// long lists feel slow, and Reduce motion (system or app setting) collapses
/// the animation to zero.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 12,
    this.maxAnimatedItems = 6,
  });

  final int index;
  final Widget child;
  final double offsetY;
  final int maxAnimatedItems;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(
      context,
      AppMotion.normal +
          AppMotion.stagger(
            index.clamp(0, maxAnimatedItems).toInt(),
            base: const Duration(milliseconds: 40),
          ),
    );
    if (duration == Duration.zero || index >= maxAnimatedItems) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: AppMotion.easeOut,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, offsetY * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
