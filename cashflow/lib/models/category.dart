import 'package:equatable/equatable.dart';

import '../core/utils/json_utils.dart';
import 'enums.dart';

/// Income, expense or transfer category.
class Category extends Equatable {
  const Category({
    required this.categoryId,
    required this.categoryName,
    required this.categoryType,
    this.icon,
    this.color,
    this.isArchived = false,
  });

  final int categoryId;
  final String categoryName;
  final CategoryType categoryType;
  final String? icon;
  final String? color;
  final bool isArchived;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      categoryId: asInt(json['category_id']),
      categoryName: asString(json['category_name']),
      categoryType: CategoryType.fromValue(json['category_type']),
      icon: asStringOrNull(json['icon']),
      color: asStringOrNull(json['color']),
      isArchived: asBool(json['is_archived']),
    );
  }

  @override
  List<Object?> get props => [
    categoryId,
    categoryName,
    categoryType,
    icon,
    color,
    isArchived,
  ];
}
