import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../app/constants.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/api_support.dart';
import '../../../core/network/request_throttle.dart';
import '../../categories/domain/category.dart';
import '../domain/difficulty.dart';
import '../domain/question.dart';
import 'question_dto.dart';
import 'session_token_store.dart';

/// Fetches questions from Open Trivia DB and handles every `response_code`.
class TriviaApi {
  TriviaApi(this._client, this._throttle, this._tokens, {Random? random})
    : _random = random ?? Random();

  final http.Client _client;
  final RequestThrottle _throttle;
  final SessionTokenStore _tokens;
  final Random _random;

  Future<Result<List<Question>>> fetchQuestions({
    required Category category,
    required Difficulty difficulty,
  }) async {
    try {
      return Ok(await _load(category, difficulty, canRecover: true));
    } catch (e) {
      return Err(messageForError(e));
    }
  }

  // [canRecover] allows ONE token fix (code 3 or 4); after that we give up
  // so we can never loop against the rate-limited server.
  Future<List<Question>> _load(
    Category category,
    Difficulty difficulty, {
    required bool canRecover,
  }) async {
    final token = _tokens.read() ?? await _requestNewToken();
    final url = Uri.parse(openTdbQuestionsUrl).replace(
      queryParameters: {
        'amount': '$questionsPerRound',
        'category': '${category.id}',
        'difficulty': difficulty.name,
        'type': 'multiple',
        'encode': 'url3986',
        'token': token,
      },
    );
    final json = await _throttle.run(() => getJson(_client, url));

    switch (json['response_code'] as int) {
      case 0:
        return (json['results'] as List)
            .map((e) => questionFromJson(e as Map<String, dynamic>, _random))
            .toList();
      case 1:
        throw const ApiFailure(noResultsMessage);
      case 3 when canRecover:
        await _tokens
            .clear(); // token unknown: the next _load asks for a new one
        return _load(category, difficulty, canRecover: false);
      case 4 when canRecover:
        await _resetToken(token); // all questions seen: reset keeps the token
        return _load(category, difficulty, canRecover: false);
      case 5:
        throw const ApiFailure(busyMessage);
      default: // 2, or 3/4 again after the retry
        throw const ApiFailure(genericMessage);
    }
  }

  Future<String> _requestNewToken() async {
    final url = Uri.parse('$openTdbTokenUrl?command=request');
    final json = await _throttle.run(() => getJson(_client, url));
    _throwIfTokenCallFailed(json['response_code']);
    final token = json['token'] as String;
    await _tokens.save(token);
    return token;
  }

  Future<void> _resetToken(String token) async {
    final url = Uri.parse('$openTdbTokenUrl?command=reset&token=$token');
    final json = await _throttle.run(() => getJson(_client, url));
    _throwIfTokenCallFailed(json['response_code']);
  }

  // Token calls can be rate-limited too (code 5): show the friendly
  // "busy" message instead of the generic one.
  void _throwIfTokenCallFailed(Object? code) {
    if (code == 5) throw const ApiFailure(busyMessage);
    if (code != 0) throw const ApiFailure(genericMessage);
  }
}
