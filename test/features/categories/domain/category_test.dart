import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';

void main() {
  test('equal categories are == and share hashCode', () {
    expect(Category(9, 'General'), Category(9, 'General'));
    expect(Category(9, 'General').hashCode, Category(9, 'General').hashCode);
    expect(Category(9, 'General'), isNot(Category(10, 'General')));
    expect(Category(9, 'General'), isNot(Category(9, 'Books')));
  });
}
