import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/data/session_token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('save, read and clear a token', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SessionTokenStore(await SharedPreferences.getInstance());
    expect(store.read(), isNull);
    await store.save('abc');
    expect(store.read(), 'abc');
    await store.clear();
    expect(store.read(), isNull);
  });
}
