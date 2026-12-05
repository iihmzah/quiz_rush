import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';
import 'package:quiz_rush/features/categories/data/categories_api.dart';
import 'package:quiz_rush/features/categories/data/category_dto.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';

const _offline = 'No internet connection. Check your connection and try again.';
const _generic = 'Something went wrong loading questions. Please try again.';

final _body = jsonEncode({
  'trivia_categories': [
    {'id': 21, 'name': 'Sports'},
    {'id': 9, 'name': 'General Knowledge'},
  ],
});

CategoriesApi _api(MockClientHandler handler) => CategoriesApi(
  MockClient(handler),
  RequestThrottle(minInterval: Duration.zero),
);

void main() {
  test('categoriesFromJson sorts by name', () {
    final list = categoriesFromJson(jsonDecode(_body) as Map<String, dynamic>);
    expect(list, [
      const Category(9, 'General Knowledge'),
      const Category(21, 'Sports'),
    ]);
  });

  test('fetchCategories returns sorted list and caches it', () async {
    var calls = 0;
    final api = _api((_) async {
      calls++;
      return http.Response(_body, 200);
    });
    final first = await api.fetchCategories();
    final second = await api.fetchCategories();
    expect((first as Ok<List<Category>>).value.first.name, 'General Knowledge');
    expect(second, isA<Ok<List<Category>>>());
    expect(calls, 1);
  });

  test('SocketException and timeout map to the offline message', () async {
    final a = await _api((_) async => throw const SocketException('x'))
        .fetchCategories();
    expect((a as Err).message, _offline);
    final b = await _api((_) async => throw TimeoutException('x'))
        .fetchCategories();
    expect((b as Err).message, _offline);
  });

  test('non-200 and bad JSON map to the generic message', () async {
    final a = await _api((_) async => http.Response('', 500)).fetchCategories();
    expect((a as Err).message, _generic);
    final b = await _api((_) async => http.Response('nope', 200))
        .fetchCategories();
    expect((b as Err).message, _generic);
    final c = await _api((_) async => http.Response('{"x":1}', 200))
        .fetchCategories();
    expect((c as Err).message, _generic);
  });
}
