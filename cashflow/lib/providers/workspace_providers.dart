import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/workspace.dart';
import '../services/workspace_service.dart';
import 'auth_providers.dart';
import 'core_providers.dart';

/// Loads data from all API endpoints when the user is signed in.
final workspaceControllerProvider =
    AsyncNotifierProvider<WorkspaceController, WorkspaceData>(
      WorkspaceController.new,
    );

class WorkspaceController extends AsyncNotifier<WorkspaceData> {
  @override
  Future<WorkspaceData> build() async {
    if (ref.watch(currentFirebaseUserProvider) == null) {
      return const WorkspaceData();
    }
    return ref.watch(workspaceServiceProvider).fetchAll();
  }

  Future<void> refresh() async {
    if (ref.read(currentFirebaseUserProvider) == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(workspaceServiceProvider).fetchAll(),
    );
  }

  /// Keeps local workspace state in sync after creating a tag inline.
  void addTag(TagRecord tag) {
    final data = state.value;
    if (data == null || data.tags.any((item) => item.tagId == tag.tagId)) {
      return;
    }
    state = AsyncData(
      data._copyTags(tags: [...data.tags, tag], transactionTags: null),
    );
  }

  /// Replaces the links for one transaction so reopening the editor reflects
  /// tag changes without refetching the whole workspace.
  void replaceTransactionTags(
    int transactionId,
    List<TransactionTagRecord> links,
  ) {
    final data = state.value;
    if (data == null) return;
    state = AsyncData(
      data._copyTags(
        tags: null,
        transactionTags: [
          for (final link in data.transactionTags)
            if (link.transactionId != transactionId) link,
          ...links,
        ],
      ),
    );
  }
}

extension on WorkspaceData {
  WorkspaceData _copyTags({
    List<TagRecord>? tags,
    List<TransactionTagRecord>? transactionTags,
  }) {
    return WorkspaceData(
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      goals: goals,
      goalContributions: goalContributions,
      budgetCategories: budgetCategories,
      transactionTags: transactionTags ?? this.transactionTags,
      transactionAttachments: transactionAttachments,
      transactionReceipts: transactionReceipts,
      tags: tags ?? this.tags,
      merchants: merchants,
      currencies: currencies,
      recurringTransactions: recurringTransactions,
      bills: bills,
      billPayments: billPayments,
      devices: devices,
      userAvatars: userAvatars,
      userSettings: userSettings,
      users: users,
      currentUser: currentUser,
    );
  }
}

final tagsProvider = Provider<List<TagRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.tags ?? const [];
});

final merchantsProvider = Provider<List<MerchantRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.merchants ?? const [];
});

final apiCurrenciesProvider = Provider<List<CurrencyRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.currencies ?? const [];
});

final billsProvider = Provider<List<BillRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.bills ?? const [];
});

final recurringTransactionsProvider =
    Provider<List<RecurringTransactionRecord>>((ref) {
      return ref
              .watch(workspaceControllerProvider)
              .value
              ?.recurringTransactions ??
          const [];
    });

final devicesProvider = Provider<List<DeviceRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.devices ?? const [];
});

final userAvatarsProvider = Provider<List<UserAvatarRecord>>((ref) {
  return ref.watch(workspaceControllerProvider).value?.userAvatars ?? const [];
});
