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

  test('the 5 s gap is counted from when the previous request FINISHED', () {
    fakeAsync((async) {
      final throttle = RequestThrottle(minInterval: const Duration(seconds: 5));
      var started = 0;
      // The first request is slow: it takes 2 s to answer.
      throttle.run(() async {
        started++;
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      throttle.run(() async => started++);
      async.flushMicrotasks();
      expect(started, 1);

      // 5 s after the first STARTED is not enough (it finished at 2 s).
      async.elapse(const Duration(seconds: 5));
      expect(started, 1);
      async.elapse(const Duration(milliseconds: 1999));
      expect(started, 1);

      // 5 s after the first FINISHED (2 s + 5 s = 7 s) the second starts.
      async.elapse(const Duration(milliseconds: 1));
      expect(started, 2);
    });
  });
}
