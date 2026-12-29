import 'package:freezed_annotation/freezed_annotation.dart';

/// Subcategories always have the type of their parent.
enum CategoryType {
  @JsonValue('expense')
  expense,

  @JsonValue('income')
  income,
}
