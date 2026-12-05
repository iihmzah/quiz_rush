import '../domain/category.dart';

/// Reads `{"trivia_categories":[{"id":9,"name":"..."}]}` into a list sorted by name.
List<Category> categoriesFromJson(Map<String, dynamic> json) {
  final list = (json['trivia_categories'] as List)
      .map((e) => e as Map<String, dynamic>)
      .map((e) => Category(e['id'] as int, e['name'] as String))
      .toList();
  list.sort((a, b) => a.name.compareTo(b.name));
  return list;
}
