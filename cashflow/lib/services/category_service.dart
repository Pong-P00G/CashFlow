import '../core/network/api_client.dart';
import '../core/utils/json_utils.dart';
import '../models/category.dart';
import '../models/enums.dart';

/// REST calls for categories.
class CategoryService {
  CategoryService(this._api);

  final ApiClient _api;

  Future<List<Category>> list() async {
    final data = await _api.get(
      '/categories',
      query: {'skip': 0, 'limit': 500},
    );
    return asMapList(data).map(Category.fromJson).toList();
  }

  Future<Category> create({
    required String name,
    required CategoryType type,
    String? icon,
    String? color,
  }) async {
    final data = await _api.post(
      '/categories',
      data: {
        'category_name': name.trim(),
        'category_type': type.value,
        if (icon != null) 'icon': icon,
        if (color != null) 'color': color,
      },
    );
    return Category.fromJson(asMap(data));
  }

  Future<Category> update(
    int categoryId, {
    String? name,
    CategoryType? type,
    String? icon,
    String? color,
    bool? isArchived,
  }) async {
    final data = await _api.patch(
      '/categories/$categoryId',
      data: {
        if (name != null) 'category_name': name.trim(),
        if (type != null) 'category_type': type.value,
        if (icon != null) 'icon': icon,
        if (color != null) 'color': color,
        if (isArchived != null) 'is_archived': isArchived,
      },
    );
    return Category.fromJson(asMap(data));
  }

  Future<void> delete(int categoryId) async {
    await _api.delete('/categories/$categoryId');
  }
}
