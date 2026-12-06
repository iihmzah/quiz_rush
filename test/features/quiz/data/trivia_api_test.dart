import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/quiz/data/session_token_store.dart';
import 'package:quiz_rush/features/quiz/data/trivia_api.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _category = Category(9, 'General Knowledge');
const _offline = 'No internet connection. Check your connection and try again.';
const _noResults =
    'Not enough questions for this category and difficulty. Try another combination.';
const _generic = 'Something went wrong loading questions. Please try again.';
const _busy = 'The quiz server is busy. Wait a few seconds and try again.';

String _questions([int n = 10]) => jsonEncode({
  'response_code': 0,
  'results': List.generate(
    n,
    (i) => {
      'type': 'multiple',
      'difficulty': 'easy',
      'category': 'General%20Knowledge',
      'question': 'Question%20$i%3F',
      'correct_answer': 'A',
      'incorrect_answers': ['B', 'C', 'D'],
    },
  ),
});

String _code(int c) => jsonEncode({'response_code': c, 'results': []});
String _token(String t) => jsonEncode({'response_code': 0, 'token': t});

/// Builds the API with a MockClient; [respond] gets each request and the
/// list [log] records every URL so tests can count calls.
Future<(TriviaApi, SessionTokenStore)> _make(
  List<Uri> log,
  http.Response Function(Uri url) respond, {
  Map<String, Object> prefs = const {},
  Duration interval = Duration.zero,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final store = SessionTokenStore(await SharedPreferences.getInstance());
  final client = MockClient((req) async {
    log.add(req.url);
    return respond(req.url);
  });
  final api = TriviaApi(
    client,
    RequestThrottle(minInterval: interval),
    store,
    random: Random(1),
  );
  return (api, store);
}

bool _isToken(Uri u) => u.path.endsWith('api_token.php');

void main() {
  test('happy path: requests token, saves it, returns 10 questions', () async {
    final log = <Uri>[];
    final (api, store) = await _make(
      log,
      (u) => http.Response(_isToken(u) ? _token('T1') : _questions(), 200),
    );
    final result = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect((result as Ok<List<Question>>).value, hasLength(10));
    expect(result.value.first.text, 'Question 0?');
    expect(store.read(), 'T1');
    expect(log, hasLength(2));
    expect(log[0].queryParameters['command'], 'request');
    final url = log[1].toString();
    expect(url, contains('encode=url3986'));
    expect(url, contains('category=9'));
    expect(url, contains('difficulty=easy'));
    expect(url, contains('amount=10'));
    expect(url, contains('type=multiple'));
    expect(url, contains('token=T1'));
  });

  test('stored token is reused without requesting a new one', () async {
    final log = <Uri>[];
    final (api, _) = await _make(
      log,
      (_) => http.Response(_questions(), 200),
      prefs: {'opentdb_token': 'OLD'},
    );
    await api.fetchQuestions(category: _category, difficulty: Difficulty.hard);
    expect(log, hasLength(1));
    expect(log.single.queryParameters['token'], 'OLD');
  });

  test('code 1 -> not enough questions message', () async {
    final (api, _) = await _make(
      [],
      (u) => http.Response(_isToken(u) ? _token('T') : _code(1), 200),
    );
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect((r as Err).message, _noResults);
  });

  test('code 2 -> generic message, code 5 -> busy message', () async {
    final (a, _) = await _make(
      [],
      (_) => http.Response(_code(2), 200),
      prefs: {'opentdb_token': 'T'},
    );
    expect(
      ((await a.fetchQuestions(
        category: _category,
        difficulty: Difficulty.easy,
      )) as Err).message,
      _generic,
    );
    final (b, _) = await _make(
      [],
      (_) => http.Response(_code(5), 200),
      prefs: {'opentdb_token': 'T'},
    );
    expect(
      ((await b.fetchQuestions(
        category: _category,
        difficulty: Difficulty.easy,
      )) as Err).message,
      _busy,
    );
  });

  test('code 4 -> exactly one reset, then retry succeeds', () async {
    final log = <Uri>[];
    var questionCalls = 0;
    final (api, _) = await _make(log, (u) {
      if (u.queryParameters['command'] == 'reset') {
        return http.Response(_token('T'), 200);
      }
      questionCalls++;
      return http.Response(questionCalls == 1 ? _code(4) : _questions(), 200);
    }, prefs: {'opentdb_token': 'T'});
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect(r, isA<Ok<List<Question>>>());
    expect(
      log.where((u) => u.queryParameters['command'] == 'reset'),
      hasLength(1),
    );
    expect(log, hasLength(3));
  });

  test('code 4 twice -> Err and no loop', () async {
    final log = <Uri>[];
    final (api, _) = await _make(log, (u) {
      if (u.queryParameters['command'] == 'reset') {
        return http.Response(_token('T'), 200);
      }
      return http.Response(_code(4), 200);
    }, prefs: {'opentdb_token': 'T'});
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect(r, isA<Err<List<Question>>>());
    // questions + reset + questions (token already stored)
    expect(log, hasLength(3));
  });

  test('code 3 -> clears token, requests a new one once, retries', () async {
    final log = <Uri>[];
    var questionCalls = 0;
    final (api, store) = await _make(log, (u) {
      if (_isToken(u)) return http.Response(_token('NEW'), 200);
      questionCalls++;
      return http.Response(questionCalls == 1 ? _code(3) : _questions(), 200);
    }, prefs: {'opentdb_token': 'BAD'});
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect(r, isA<Ok<List<Question>>>());
    expect(
      log.where((u) => u.queryParameters['command'] == 'request'),
      hasLength(1),
    );
    expect(log.last.queryParameters['token'], 'NEW');
    expect(store.read(), 'NEW');
  });

  test('code 3 twice -> Err after a single recovery', () async {
    final log = <Uri>[];
    final (api, _) = await _make(
      log,
      (u) => http.Response(_isToken(u) ? _token('N') : _code(3), 200),
      prefs: {'opentdb_token': 'BAD'},
    );
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect(r, isA<Err<List<Question>>>());
    expect(log, hasLength(3)); // questions, new token, questions
  });

  test('SocketException -> offline message', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SessionTokenStore(await SharedPreferences.getInstance());
    final api = TriviaApi(
      MockClient((_) async => throw const SocketException('no network')),
      RequestThrottle(minInterval: Duration.zero),
      store,
    );
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect((r as Err).message, _offline);
  });

  test('non-200, bad JSON and malformed encoding -> generic message', () async {
    final (a, _) = await _make(
      [],
      (_) => http.Response('', 503),
      prefs: {'opentdb_token': 'T'},
    );
    expect(
      ((await a.fetchQuestions(
        category: _category,
        difficulty: Difficulty.easy,
      )) as Err).message,
      _generic,
    );
    final (b, _) = await _make(
      [],
      (_) => http.Response('<html>', 200),
      prefs: {'opentdb_token': 'T'},
    );
    expect(
      ((await b.fetchQuestions(
        category: _category,
        difficulty: Difficulty.easy,
      )) as Err).message,
      _generic,
    );
    final bad = _questions().replaceFirst('Question%200%3F', '100%');
    final (c, _) = await _make(
      [],
      (_) => http.Response(bad, 200),
      prefs: {'opentdb_token': 'T'},
    );
    expect(
      ((await c.fetchQuestions(
        category: _category,
        difficulty: Difficulty.easy,
      )) as Err).message,
      _generic,
    );
  });

  test('two fetches cannot start within 5 seconds of each other', () {
    fakeAsync((async) {
      SharedPreferences.setMockInitialValues({'opentdb_token': 'T'});
      var started = 0;
      late TriviaApi api;
      SharedPreferences.getInstance().then((prefs) {
        api = TriviaApi(
          MockClient((_) async {
            started++;
            return http.Response(_questions(), 200);
          }),
          RequestThrottle(), // real 5 s interval
          SessionTokenStore(prefs),
        );
      });
      async.flushMicrotasks();

      api.fetchQuestions(category: _category, difficulty: Difficulty.easy);
      api.fetchQuestions(category: _category, difficulty: Difficulty.easy);
      async.flushMicrotasks();
      expect(started, 1);
      async.elapse(const Duration(seconds: 4));
      expect(started, 1);
      async.elapse(const Duration(seconds: 1));
      expect(started, 2);
    });
  });

  test('code 5 on the token request -> busy message', () async {
    final log = <Uri>[];
    final (api, _) = await _make(log, (_) => http.Response(_code(5), 200));
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect((r as Err).message, _busy);
    expect(log, hasLength(1)); // only the token request, no questions call
  });

  test('code 5 on the token reset -> busy message', () async {
    final (api, _) = await _make([], (u) {
      if (u.queryParameters['command'] == 'reset') {
        return http.Response(_code(5), 200);
      }
      return http.Response(_code(4), 200);
    }, prefs: {'opentdb_token': 'T'});
    final r = await api.fetchQuestions(
      category: _category,
      difficulty: Difficulty.easy,
    );
    expect((r as Err).message, _busy);
  });

  test('token request and questions request are at least 5 s apart', () {
    fakeAsync((async) {
      SharedPreferences.setMockInitialValues({}); // no stored token
      final startTimes = <Duration>[];
      late TriviaApi api;
      SharedPreferences.getInstance().then((prefs) {
        api = TriviaApi(
          MockClient((req) async {
            startTimes.add(async.elapsed);
            return http.Response(
              _isToken(req.url) ? _token('T1') : _questions(),
              200,
            );
          }),
          RequestThrottle(), // real 5 s interval
          SessionTokenStore(prefs),
        );
      });
      async.flushMicrotasks();

      api.fetchQuestions(category: _category, difficulty: Difficulty.easy);
      async.elapse(const Duration(seconds: 10));
      expect(startTimes, hasLength(2)); // token, then questions
      expect(
        startTimes[1] - startTimes[0],
        greaterThanOrEqualTo(const Duration(seconds: 5)),
      );
    });
  });
}
