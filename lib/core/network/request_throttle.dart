import 'dart:async';

import '../../app/constants.dart';

/// Makes sure requests start at least [minInterval] apart (Open Trivia DB
/// allows 1 request per 5 s). Calls are queued one behind the other.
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
    // The next request may start [minInterval] after THIS one starts.
    // Future.delayed (not DateTime.now) so fakeAsync can control it in tests.
    Future<void>.delayed(minInterval).then((_) => nextGate.complete());
    return request();
  }
}
