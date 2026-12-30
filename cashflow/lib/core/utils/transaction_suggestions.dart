import '../../models/category.dart';
import '../../models/enums.dart';
import '../../models/transaction.dart';

/// Local, history-based suggestions for the quick-add transaction flow.
///
/// Everything here is deterministic and uses only data already loaded in the
/// app, so suggestions work instantly and without extra API calls.
class TransactionSuggestions {
  TransactionSuggestions._();

  /// Transactions older than this still affect "last used" ordering, but only
  /// recent activity contributes to the frequency score.
  static const recentWindow = Duration(days: 90);

  static CategoryType categoryTypeFor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return CategoryType.income;
      case TransactionType.expense:
        return CategoryType.expense;
      case TransactionType.transfer:
        return CategoryType.transfer;
    }
  }

  static bool _matchesType(Category category, TransactionType type) {
    return category.categoryType == categoryTypeFor(type);
  }

  /// Active categories for [type], most useful first.
  ///
  /// Ranking is: usage count in the last 90 days, then most recently used,
  /// then alphabetical for categories that have never been used.
  static List<Category> rankedCategories({
    required List<Category> categories,
    required List<TransactionModel> transactions,
    required TransactionType type,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final cutoff = current.subtract(recentWindow);
    final active = categories
        .where((item) => !item.isArchived && _matchesType(item, type))
        .toList();
    final activeIds = active.map((item) => item.categoryId).toSet();
    final counts = <int, int>{};
    final lastUsed = <int, DateTime>{};

    for (final transaction in transactions) {
      if (transaction.type != type) continue;
      if (transaction.status == TransactionStatus.failed) continue;
      if (!activeIds.contains(transaction.categoryId)) continue;

      final date = transaction.transactionDate;
      final previous = lastUsed[transaction.categoryId];
      if (previous == null || date.isAfter(previous)) {
        lastUsed[transaction.categoryId] = date;
      }
      if (!date.isBefore(cutoff) && !date.isAfter(current)) {
        counts[transaction.categoryId] =
            (counts[transaction.categoryId] ?? 0) + 1;
      }
    }

    active.sort((a, b) {
      final countA = counts[a.categoryId] ?? 0;
      final countB = counts[b.categoryId] ?? 0;
      if (countA != countB) return countB.compareTo(countA);

      final usedA = lastUsed[a.categoryId];
      final usedB = lastUsed[b.categoryId];
      if (usedA != null && usedB != null) {
        final byDate = usedB.compareTo(usedA);
        if (byDate != 0) return byDate;
      } else if (usedA != null) {
        return -1;
      } else if (usedB != null) {
        return 1;
      }

      return a.categoryName.toLowerCase().compareTo(
        b.categoryName.toLowerCase(),
      );
    });

    return active;
  }

  /// Up to [limit] recent descriptions/merchants of the same [type].
  ///
  /// When [query] is non-empty, only entries containing it are returned; an
  /// exact match is hidden because selecting it would not change anything.
  static List<String> descriptionSuggestions({
    required List<TransactionModel> transactions,
    required TransactionType type,
    String query = '',
    int limit = 3,
  }) {
    final needle = query.trim().toLowerCase();
    final sorted = [...transactions]
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final seen = <String>{};
    final result = <String>[];

    for (final transaction in sorted) {
      if (transaction.type != type) continue;
      if (transaction.status == TransactionStatus.failed) continue;

      for (final raw in [transaction.description, transaction.merchantName]) {
        final text = raw?.trim() ?? '';
        if (text.isEmpty) continue;
        final lower = text.toLowerCase();
        if (!seen.add(lower)) continue;
        if (needle.isNotEmpty) {
          if (lower == needle || !lower.contains(needle)) continue;
        }
        result.add(text);
        if (result.length >= limit) return result;
      }
    }
    return result;
  }

  /// The category used the last time a similar description or merchant was
  /// entered, if it is still an active category for [type].
  static int? categorySuggestion({
    required String description,
    required List<TransactionModel> transactions,
    required List<Category> categories,
    required TransactionType type,
  }) {
    final query = description.trim().toLowerCase();
    if (query.length < 2) return null;

    final activeIds = categories
        .where((item) => !item.isArchived && _matchesType(item, type))
        .map((item) => item.categoryId)
        .toSet();
    if (activeIds.isEmpty) return null;

    final sorted = [...transactions]
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    for (final transaction in sorted) {
      if (transaction.type != type) continue;
      if (transaction.status == TransactionStatus.failed) continue;
      if (!activeIds.contains(transaction.categoryId)) continue;

      for (final raw in [transaction.description, transaction.merchantName]) {
        final candidate = raw?.trim().toLowerCase() ?? '';
        if (candidate.length < 2) continue;
        if (candidate == query ||
            candidate.contains(query) ||
            query.contains(candidate)) {
          return transaction.categoryId;
        }
      }
    }
    return null;
  }
}
