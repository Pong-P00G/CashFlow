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
