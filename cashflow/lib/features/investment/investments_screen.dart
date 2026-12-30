import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/investment.dart';
import '../../providers/investment_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/app_bar_action.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/brand_backdrop.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/staggered_entrance.dart';
import 'investment_form.dart';

/// Investment / portfolio tracker: total value hero and a list of holdings
/// with market value and unrealized gain/loss.
class InvestmentsScreen extends ConsumerStatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  ConsumerState<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends ConsumerState<InvestmentsScreen> {
  Future<void> _refresh() {
    return ref.read(investmentControllerProvider.notifier).refresh();
  }

  Future<void> _add() async {
    final created = await showInvestmentFormSheet(context);
    if (created == true && mounted) {
      showAppSnackBar(context, 'Investment added');
    }
  }

  Future<void> _edit(InvestmentModel investment) async {
    final updated = await showInvestmentFormSheet(
      context,
      investment: investment,
    );
    if (updated == true && mounted) {
      showAppSnackBar(context, 'Investment updated');
    }
  }

  Future<void> _delete(InvestmentModel investment) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete investment?',
      message:
          'Remove ${investment.ticker} from your portfolio? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(investmentControllerProvider.notifier)
          .delete(investment.id);
      if (!mounted) return;
      showAppSnackBar(context, 'Investment deleted');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not delete this investment.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final investmentsState = ref.watch(investmentControllerProvider);
    final totalValue = ref.watch(totalPortfolioValueProvider);
    final totalGainLoss = ref.watch(totalGainLossProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Investments'),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add investment',
            onPressed: _add,
          ),
        ],
      ),
      body: AsyncValueView<List<InvestmentModel>>(
        value: investmentsState,
        onRetry: _refresh,
        builder: (investments) {
          final holdings = [...investments]
            ..sort((a, b) => b.marketValue.compareTo(a.marketValue));
          final costBasis = holdings.fold<double>(
            0,
            (sum, item) => sum + item.costBasis,
          );

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                28 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _PortfolioHero(
                  totalValue: totalValue,
                  totalGainLoss: totalGainLoss,
                  costBasis: costBasis,
                  count: holdings.length,
                  currency: currency,
                ),
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Holdings',
                  actionLabel: 'Add',
                  onAction: _add,
                ),
                const SizedBox(height: 10),
                if (holdings.isEmpty)
                  EmptyState(
                    icon: AppIcons.investment(size: 28, color: scheme.accent),
                    title: 'No investments yet',
                    message: 'Add stocks, crypto or funds to track your portfolio value and performance.',
                    actionLabel: 'Add investment',
                    onAction: _add,
                  )
                else
                  for (var i = 0; i < holdings.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StaggeredEntrance(
                        index: i,
                        child: _HoldingCard(
                          investment: holdings[i],
                          onTap: () => _edit(holdings[i]),
                          onEdit: () => _edit(holdings[i]),
                          onDelete: () => _delete(holdings[i]),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PortfolioHero extends StatelessWidget {
  const _PortfolioHero({
    required this.totalValue,
    required this.totalGainLoss,
    required this.costBasis,
    required this.count,
    required this.currency,
  });

  final double totalValue;
  final double totalGainLoss;
  final double costBasis;
  final int count;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gainRatio = costBasis > 0 ? totalGainLoss / costBasis : 0.0;
    final isGain = totalGainLoss >= 0;
    final accent = isGain ? AppColors.emeraldBright : AppColors.coralBright;
    final sign = totalGainLoss > 0
        ? '+'
        : totalGainLoss < 0
        ? '-'
        : '';
    final percentText = '$sign${(gainRatio.abs() * 100).toStringAsFixed(1)}%';

    return HeroBackdrop(
      gradient: AppColors.heroGradient,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    'PORTFOLIO VALUE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AppIcons.netWorth(size: 18, color: Colors.white70),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(totalValue, currency: currency),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              count == 0
                  ? 'Start building your portfolio'
                  : '$count ${count == 1 ? 'holding' : 'holdings'} · tracked in $currency',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.42)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    isGain
                        ? AppIcons.trendUp(size: 15, color: accent)
                        : AppIcons.trendDown(size: 15, color: accent),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${Formatters.money(totalGainLoss, currency: currency, alwaysShowSign: true)} ($percentText) all time',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({
    required this.investment,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final InvestmentModel investment;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = _typeColor(investment.type, scheme);
    final gain = investment.gainLoss;
    final gainColor = gain > 0
        ? scheme.positive
        : gain < 0
        ? scheme.negative
        : scheme.onSurfaceVariant;
    final sign = gain > 0
        ? '+'
        : gain < 0
        ? '-'
        : '';
    final percentText =
        '$sign${(investment.gainLossPercent.abs() * 100).toStringAsFixed(2)}%';
    final gainText =
        '${Formatters.money(gain, currency: investment.currency, alwaysShowSign: true)} ($percentText)';

    return AppCard(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(
                icon: investment.type.iconAsset,
                colorHex: AppColors.toHex(accent),
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            investment.ticker,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            investment.type.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      investment.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: 'Investment actions',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit investment')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete investment'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Market value',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Formatters.money(
                          investment.marketValue,
                          currency: investment.currency,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Gain / loss',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        gainText,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: gainColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_formatShares(investment.shares)} shares at ${Formatters.money(investment.buyPrice, currency: investment.currency)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.date(investment.addedDate),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Color _typeColor(InvestmentType type, ColorScheme scheme) {
    switch (type) {
      case InvestmentType.stock:
        return scheme.accent;
      case InvestmentType.crypto:
        return scheme.warning;
      case InvestmentType.fund:
        return scheme.info;
      case InvestmentType.other:
        return scheme.brightness == Brightness.dark
            ? AppColors.forDarkSurface(AppColors.blush)
            : AppColors.blush;
    }
  }

  static String _formatShares(double shares) {
    if (shares == shares.roundToDouble()) return shares.toStringAsFixed(0);
    var text = shares.toStringAsFixed(6);
    text = text.replaceFirst(RegExp(r'0+$'), '');
    return text.replaceFirst(RegExp(r'\.$'), '');
  }
}
