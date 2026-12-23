import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/enums.dart';
import '../models/savings_goal.dart';

/// REST calls for savings goals and their contributions.
class GoalService {
  GoalService(this._api);

  final ApiClient _api;

  Future<List<SavingsGoal>> list() async {
    final data = await _api.get(
      '/savings-goals',
      query: {'skip': 0, 'limit': 500},
    );
    return asMapList(data).map(SavingsGoal.fromJson).toList();
  }

  Future<SavingsGoal> create(SavingsGoalInput input) async {
    final data = await _api.post('/savings-goals', data: input.toJson());
    return SavingsGoal.fromJson(asMap(data));
  }

  Future<void> delete(int goalId) async {
    await _api.delete('/savings-goals/$goalId');
  }

  /// Records a contribution and moves the goal's saved amount forward.
  Future<SavingsGoal> addContribution(
    SavingsGoal goal,
    double amount, {
    String? note,
  }) async {
    final cleaned = note?.trim();
    await _api.post(
      '/goal-contributions',
      data: {
        'goal_id': goal.goalId,
        'contribution_amount': amount,
        'contribution_date': DateTime.now().toUtc().toIso8601String(),
        if (cleaned != null && cleaned.isNotEmpty) 'note': cleaned,
        'is_successful': true,
      },
    );
    final newAmount = goal.currentAmount + amount;
    final completed = goal.targetAmount > 0 && newAmount >= goal.targetAmount;
    final data = await _api.patch(
      '/savings-goals/${goal.goalId}',
      data: {
        'current_amount': newAmount,
        if (completed) 'status': GoalStatus.completed.value,
      },
    );
    return SavingsGoal.fromJson(asMap(data));
  }
}
