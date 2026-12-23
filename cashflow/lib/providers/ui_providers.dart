import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selected tab on the Budgets & Goals screen: 0 = budgets, 1 = goals.
final budgetsTabProvider = NotifierProvider<BudgetsTabController, int>(
  BudgetsTabController.new,
);

class BudgetsTabController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    if (index == state) return;
    state = index;
  }
}
