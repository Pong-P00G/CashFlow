import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/account.dart';
import '../models/app_user.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/savings_goal.dart';
import '../models/transaction.dart';
import '../models/user_settings.dart';
import '../models/workspace.dart';

/// Everything returned by the API's list endpoints for the signed-in user.
class WorkspaceData {
  const WorkspaceData({
    this.accounts = const [],
    this.categories = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.goals = const [],
    this.goalContributions = const [],
    this.budgetCategories = const [],
    this.transactionTags = const [],
    this.transactionAttachments = const [],
    this.transactionReceipts = const [],
    this.tags = const [],
    this.merchants = const [],
    this.currencies = const [],
    this.recurringTransactions = const [],
    this.bills = const [],
    this.billPayments = const [],
    this.devices = const [],
    this.userAvatars = const [],
    this.userSettings = const [],
    this.users = const [],
    this.currentUser,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final List<TransactionModel> transactions;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<GoalContributionRecord> goalContributions;
  final List<BudgetCategoryRecord> budgetCategories;
  final List<TransactionTagRecord> transactionTags;
  final List<TransactionAttachmentRecord> transactionAttachments;
  final List<TransactionReceiptRecord> transactionReceipts;
  final List<TagRecord> tags;
  final List<MerchantRecord> merchants;
  final List<CurrencyRecord> currencies;
  final List<RecurringTransactionRecord> recurringTransactions;
  final List<BillRecord> bills;
  final List<BillPaymentRecord> billPayments;
  final List<DeviceRecord> devices;
  final List<UserAvatarRecord> userAvatars;
  final List<UserSettings> userSettings;
  final List<AppUser> users;
  final AppUser? currentUser;
}

/// Fetches data from every GET endpoint of the API in one parallel pass.
class WorkspaceService {
  WorkspaceService(this._api);

  final ApiClient _api;

  static const _listQuery = {'skip': 0, 'limit': 500};

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final data = await _api.get(path, query: _listQuery);
    return asMapList(data);
  }

  Future<WorkspaceData> fetchAll() async {
    final results = await Future.wait<dynamic>([
      _api.get('/users/me'),
      _list('/users'),
      _list('/accounts'),
      _list('/categories'),
      _list('/transections'),
      _list('/budgets'),
      _list('/savings-goals'),
      _list('/goal-contributions'),
      _list('/budget-categories'),
      _list('/transaction-tags'),
      _list('/transaction-attachments'),
      _list('/transaction-receipts'),
      _list('/tags'),
      _list('/merchants'),
      _list('/currencies'),
      _list('/recurring-transactions'),
      _list('/bills'),
      _list('/bill-payments'),
      _list('/devices'),
      _list('/user-avatars'),
      _list('/user-settings'),
    ]);

    List<Map<String, dynamic>> rows(int index) =>
        results[index] as List<Map<String, dynamic>>;

    final me = asMap(results[0]);

    return WorkspaceData(
      currentUser: me.isEmpty ? null : AppUser.fromJson(me),
      users: rows(1).map(AppUser.fromJson).toList(),
      accounts: rows(2).map(Account.fromJson).toList(),
      categories: rows(3).map(Category.fromJson).toList(),
      transactions: rows(4).map(TransactionModel.fromJson).toList(),
      budgets: rows(5).map(Budget.fromJson).toList(),
      goals: rows(6).map(SavingsGoal.fromJson).toList(),
      goalContributions: rows(7).map(GoalContributionRecord.fromJson).toList(),
      budgetCategories: rows(8).map(BudgetCategoryRecord.fromJson).toList(),
      transactionTags: rows(9).map(TransactionTagRecord.fromJson).toList(),
      transactionAttachments:
          rows(10).map(TransactionAttachmentRecord.fromJson).toList(),
      transactionReceipts:
          rows(11).map(TransactionReceiptRecord.fromJson).toList(),
      tags: rows(12).map(TagRecord.fromJson).toList(),
      merchants: rows(13).map(MerchantRecord.fromJson).toList(),
      currencies: rows(14).map(CurrencyRecord.fromJson).toList(),
      recurringTransactions:
          rows(15).map(RecurringTransactionRecord.fromJson).toList(),
      bills: rows(16).map(BillRecord.fromJson).toList(),
      billPayments: rows(17).map(BillPaymentRecord.fromJson).toList(),
      devices: rows(18).map(DeviceRecord.fromJson).toList(),
      userAvatars: rows(19).map(UserAvatarRecord.fromJson).toList(),
      userSettings: rows(20).map(UserSettings.fromJson).toList(),
    );
  }
}
