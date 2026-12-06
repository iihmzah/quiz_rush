import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // flutter create only adds INTERNET to the debug/profile manifests, so a
  // release APK would fail every request without it in the main manifest.
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('main manifest declares the INTERNET permission', () {
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('app label is QuizRush', () {
    expect(manifest, contains('android:label="QuizRush"'));
  });
}
