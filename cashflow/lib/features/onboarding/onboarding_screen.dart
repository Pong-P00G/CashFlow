import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/globe_illustration.dart';
import '../../widgets/primary_button.dart';

enum _ArtworkKind { overview, plan, insights }

class _OnboardingPage {
  const _OnboardingPage({
    required this.step,
    required this.title,
    required this.message,
    required this.gradient,
    required this.artwork,
  });

  final String step;
  final String title;
  final String message;
  final LinearGradient gradient;
  final _ArtworkKind artwork;
}

const _pages = <_OnboardingPage>[
  _OnboardingPage(
    step: '01',
    title: 'Smart finance for everyday life',
    message:
        'Track every account, expense and goal in one beautifully simple place.',
    gradient: AppColors.authGradient,
    artwork: _ArtworkKind.overview,
  ),
  _OnboardingPage(
    step: '02',
    title: 'Budgets and goals that work',
    message: 'Set spending limits and savings targets. See your progress at a glance.',
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF08A4B), Color(0xFFD9612B), Color(0xFF8A3410)],
    ),
    artwork: _ArtworkKind.plan,
  ),
  _OnboardingPage(
    step: '03',
    title: 'Clear reports, better choices',
    message: 'Understand where your money goes with simple monthly charts.',
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF5A5248), Color(0xFF36302A), Color(0xFF1C1915)],
    ),
    artwork: _ArtworkKind.insights,
  ),
];

/// First-run introduction. Marks onboarding as seen when skipped or finished.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    await ref.read(settingsControllerProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go('/login');
  }

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLast = _index == _pages.length - 1;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) {
                    return _OnboardingSlide(page: _pages[index]);
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 6, 24, 20 + bottomInset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _pages.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: i == _index ? 28 : 8,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? scheme.primary
                                  : scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: isLast ? 'Get started' : 'Next',
                      icon: Icons.arrow_forward_rounded,
                      loading: _finishing,
                      onPressed: _next,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: topInset + 24,
            right: 32,
            child: Material(
              color: Colors.white.withValues(alpha: 0.16),
              shape: StadiumBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _finishing ? null : _finish,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: Text(
                    'Skip',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Column(
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: HeroBackdrop(
                  gradient: page.gradient,
                  borderRadius: BorderRadius.circular(34),
                  child: Stack(
                    children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: 344,
                              height: 224,
                              child: _OnboardingArtwork(kind: page.artwork),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18,
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Text(
                            '${page.step} / 0${_pages.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              page.title,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                page.message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.55,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _OnboardingArtwork extends StatelessWidget {
  const _OnboardingArtwork({required this.kind});

  final _ArtworkKind kind;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case _ArtworkKind.overview:
        return const GlobeIllustration(height: 204);
      case _ArtworkKind.plan:
        return const _PlanArtwork();
      case _ArtworkKind.insights:
        return const _InsightsArtwork();
    }
  }
}

class _PlanArtwork extends StatelessWidget {
  const _PlanArtwork();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 48,
          top: 26,
          child: Transform.rotate(
            angle: -0.08,
            child: Container(
              width: 206,
              height: 144,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
            ),
          ),
        ),
        Positioned(
          left: 42,
          top: 24,
          child: Transform.rotate(
            angle: 0.035,
            child: Container(
              width: 216,
              height: 152,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 22,
                    offset: Offset(0, 12),
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCEBE2),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.savings_rounded,
                          size: 16,
                          color: AppColors.iris,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 78,
                        height: 7,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE7DC),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4DC),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '68%',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.amberDeep,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        '\$4,800',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          letterSpacing: -0.5,
                          height: 1,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '/ \$7,000',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted.withValues(alpha: 0.85),
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: 0.68,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFF0EBE1),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.iris,
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      const _MiniDot(color: AppColors.emerald),
                      const _MiniDot(color: AppColors.amber),
                      const _MiniDot(color: AppColors.coral),
                      const Spacer(),
                      Container(
                        width: 58,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE7DC),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 22,
          top: 12,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.amberGradient,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 14,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: const Icon(
              Icons.flag_rounded,
              color: AppColors.amberDeep,
              size: 23,
            ),
          ),
        ),
        Positioned(
          right: 22,
          bottom: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 16,
                  offset: Offset(0, 8),
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE1F7EE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: AppColors.emeraldStrong,
                  ),
                ),
                const SizedBox(width: 7),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2620),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 28,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDAD3C6),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniDot extends StatelessWidget {
  const _MiniDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _InsightsArtwork extends StatelessWidget {
  const _InsightsArtwork();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 54,
          top: 26,
          child: Transform.rotate(
            angle: 0.07,
            child: Container(
              width: 204,
              height: 132,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
            ),
          ),
        ),
        Positioned(
          left: 40,
          top: 24,
          child: Transform.rotate(
            angle: -0.025,
            child: Container(
              width: 218,
              height: 140,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 22,
                    offset: Offset(0, 12),
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCEBE2),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.insights_rounded,
                          size: 16,
                          color: AppColors.iris,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 66,
                            height: 6,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2A2620),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 42,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDAD3C6),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE1F7EE),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '+12%',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emeraldStrong,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              _MiniBar(height: 24, color: Color(0xFFF6D9C8)),
                              _MiniBar(height: 38, color: Color(0xFFF3B590)),
                              _MiniBar(height: 30, color: Color(0xFFF6D9C8)),
                              _MiniBar(height: 50, color: AppColors.iris),
                              _MiniBar(height: 42, color: AppColors.amber),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 52,
                          height: 52,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const SizedBox(
                                width: 52,
                                height: 52,
                                child: CircularProgressIndicator(
                                  value: 0.72,
                                  strokeWidth: 7,
                                  backgroundColor: Color(0xFFF0EBE1),
                                  color: AppColors.emerald,
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              Text(
                                '72%',
                                style: TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 24,
          top: 10,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 14,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
        Positioned(
          left: 18,
          bottom: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 14,
                  offset: Offset(0, 7),
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.emerald,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'On track',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 13,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
      ),
    );
  }
}
