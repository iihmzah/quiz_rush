import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/errors/failure.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';
import 'package:quiz_rush/features/categories/presentation/categories_providers.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';

ProviderContainer _container(http.Response Function() respond) =>
    ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        httpClientProvider.overrideWithValue(
          MockClient((_) async => respond()),
        ),
        requestThrottleProvider.overrideWithValue(
          RequestThrottle(minInterval: Duration.zero),
        ),
      ],
    );

void main() {
  test('categoriesProvider returns the sorted list', () async {
    final c = _container(
      () => http.Response(
        jsonEncode({
          'trivia_categories': [
            {'id': 10, 'name': 'Books'},
            {'id': 9, 'name': 'Art'},
          ],
        }),
        200,
      ),
    );
    final list = await c.read(categoriesProvider.future);
    expect(list.map((e) => e.name), ['Art', 'Books']);
  });

  test('categoriesProvider throws UserFacingException on Err', () async {
    final c = _container(() => http.Response('oops', 500));
    await expectLater(
      c.read(categoriesProvider.future),
      throwsA(isA<UserFacingException>()),
    );
  });

  test('selectedDifficultyProvider starts medium and can be changed', () {
    final c = _container(() => http.Response('', 500));
    expect(c.read(selectedDifficultyProvider), Difficulty.medium);
    c.read(selectedDifficultyProvider.notifier).select(Difficulty.hard);
    expect(c.read(selectedDifficultyProvider), Difficulty.hard);
  });
}
