import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';

void main() {
  test('second request starts only after minInterval has passed', () {
    fakeAsync((async) {
      final throttle = RequestThrottle(minInterval: const Duration(seconds: 5));
      var started = 0;
      Future<int> request() async => ++started;

      throttle.run(request);
      throttle.run(request);
      async.flushMicrotasks();
      expect(started, 1);

      async.elapse(const Duration(seconds: 4));
      expect(started, 1);

      async.elapse(const Duration(seconds: 1));
      expect(started, 2);
    });
  });

  test('a failing request does not block the next one', () {
    fakeAsync((async) {
      final throttle = RequestThrottle(minInterval: const Duration(seconds: 5));
      Object? error;
      int? value;
      throttle.run<int>(() async => throw StateError('boom')).catchError((
        Object e,
      ) {
        error = e;
        return 0;
      });
      throttle.run(() async => 7).then((v) => value = v);
      async.elapse(const Duration(seconds: 5));
      expect(error, isA<StateError>());
      expect(value, 7);
    });
  });
}
