import 'dart:async';

import '../../app/constants.dart';

/// Makes sure each request starts at least [minInterval] after the previous
/// one FINISHED (Open Trivia DB allows 1 request per 5 s). Calls are queued
/// one behind the other.
class RequestThrottle {
  RequestThrottle({this.minInterval = apiMinInterval});

  final Duration minInterval;

  // Completes when the next request is allowed to start.
  Future<void> _gate = Future<void>.value();

  Future<T> run<T>(Future<T> Function() request) async {
    final previousGate = _gate;
    final nextGate = Completer<void>();
    // Claim our place in the queue before waiting, so later calls wait for us.
    _gate = nextGate.future;

    await previousGate;
    try {
      return await request();
    } finally {
      // Count the 5 s from when THIS request finished (not when it started),
      // so network delays can never make the server see two requests < 5 s
      // apart. `finally` runs on errors too, so a failed request never
      // blocks the queue. Future.delayed lets fakeAsync control it in tests.
      Future<void>.delayed(minInterval).then((_) => nextGate.complete());
    }
  }
}
