import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons/app_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../models/workspace.dart';
import '../../providers/merchant_providers.dart';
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
import 'merchant_form.dart';

/// Merchants screen: manage merchants and see total spending per merchant.
class MerchantsScreen extends ConsumerStatefulWidget {
  const MerchantsScreen({super.key});

  @override
  ConsumerState<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends ConsumerState<MerchantsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(merchantsControllerProvider.notifier).refresh();
  }

  Future<void> _add() async {
    final created = await showMerchantFormSheet(context);
    if (created == true && mounted) {
      showAppSnackBar(context, 'Merchant added');
    }
  }

  Future<void> _edit(MerchantRecord merchant) async {
    final updated = await showMerchantFormSheet(context, merchant: merchant);
    if (updated == true && mounted) {
      showAppSnackBar(context, 'Merchant updated');
    }
  }

  Future<void> _delete(MerchantRecord merchant) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete merchant?',
      message:
          'Remove "${merchant.name}"? Past transactions keep their merchant name.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(merchantsControllerProvider.notifier)
          .delete(merchant.merchantId);
      if (!mounted) return;
      showAppSnackBar(context, 'Merchant deleted');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not delete this merchant.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final merchantsState = ref.watch(merchantsControllerProvider);
    final statsById = ref.watch(merchantStatsProvider);
    final currency = ref.watch(settingsControllerProvider).currencyCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchants'),
        actions: [
          AppBarAction(
            icon: Icons.add_rounded,
            tooltip: 'Add merchant',
            onPressed: _add,
          ),
        ],
      ),
      body: AsyncValueView<List<MerchantRecord>>(
        value: merchantsState,
        onRetry: _refresh,
        builder: (merchants) {
          final query = _query.trim().toLowerCase();
          final filtered = merchants.where((merchant) {
            if (query.isEmpty) return true;
            return [
              merchant.name,
              merchant.website ?? '',
              merchant.phone ?? '',
              merchant.email ?? '',
              merchant.notes ?? '',
            ].any((value) => value.toLowerCase().contains(query));
          }).toList()
            ..sort(
              (a, b) => (statsById[b.merchantId]?.totalSpent ?? 0).compareTo(
                statsById[a.merchantId]?.totalSpent ?? 0,
              ),
            );

          var totalSpent = 0.0;
          var totalTransactions = 0;
          for (final merchant in merchants) {
            final stats = statsById[merchant.merchantId];
            totalSpent += stats?.totalSpent ?? 0;
            totalTransactions += stats?.transactionCount ?? 0;
          }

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
                _MerchantsHero(
                  totalSpent: totalSpent,
                  merchantCount: merchants.length,
                  transactionCount: totalTransactions,
                  currency: currency,
                ),
                const SizedBox(height: 16),
                if (merchants.isNotEmpty) ...[
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search merchants',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: 'Merchants',
                    actionLabel: 'Add',
                    onAction: _add,
                  ),
                  const SizedBox(height: 10),
                ],
                if (merchants.isEmpty)
                  EmptyState(
                    icon: AppIcons.store(size: 22, color: scheme.accent),
                    title: 'No merchants yet',
                    message:
                        'Add stores and services to see your spending by merchant.',
                    actionLabel: 'Add merchant',
                    onAction: _add,
                  )
                else if (filtered.isEmpty)
                  EmptyState(
                    icon: AppIcons.search(size: 22, color: scheme.accent),
                    title: 'No matching merchants',
                    message: 'Try a different name or contact detail.',
                  )
                else
                  for (var i = 0; i < filtered.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StaggeredEntrance(
                        index: i,
                        child: _MerchantCard(
                          merchant: filtered[i],
                          stats:
                              statsById[filtered[i].merchantId] ??
                              const MerchantStats(
                                transactionCount: 0,
                                totalSpent: 0,
                              ),
                          currency: currency,
                          onTap: () => _edit(filtered[i]),
                          onEdit: () => _edit(filtered[i]),
                          onDelete: () => _delete(filtered[i]),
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

class _MerchantsHero extends StatelessWidget {
  const _MerchantsHero({
    required this.totalSpent,
    required this.merchantCount,
    required this.transactionCount,
    required this.currency,
  });

  final double totalSpent;
  final int merchantCount;
  final int transactionCount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                    'MERCHANT SPENDING',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                AppIcons.store(size: 18, color: Colors.white70),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.money(totalSpent, currency: currency),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              merchantCount == 0
                  ? 'Add merchants to track spending'
                  : '$merchantCount ${merchantCount == 1 ? 'merchant' : 'merchants'} · $transactionCount ${transactionCount == 1 ? 'purchase' : 'purchases'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  const _MerchantCard({
    required this.merchant,
    required this.stats,
    required this.currency,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final MerchantRecord merchant;
  final MerchantStats stats;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final contact = [
      merchant.phone,
      merchant.email,
      merchant.website,
    ].whereType<String>().map((value) => value.trim()).where((value) {
      return value.isNotEmpty;
    }).join(' · ');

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
              const CategoryBadge(
                iconData: Icons.storefront_rounded,
                size: 36,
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
                            merchant.name,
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
                            color: merchant.isActive
                                ? scheme.positiveSoft
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            merchant.isActive ? 'Active' : 'Inactive',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: merchant.isActive
                                  ? scheme.positive
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      contact.isEmpty ? 'No contact details' : contact,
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
                tooltip: 'Merchant actions',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit merchant')),
                  PopupMenuItem(value: 'delete', child: Text('Delete merchant')),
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
                      'Total spent',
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
                          stats.totalSpent,
                          currency: currency,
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
                      'Transactions',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stats.transactionCount}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (stats.lastTransactionDate != null) ...[
            const SizedBox(height: 8),
            Text(
              'Last activity ${Formatters.date(stats.lastTransactionDate!)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
