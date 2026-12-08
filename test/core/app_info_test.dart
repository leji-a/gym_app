import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/app_info.dart';

void main() {
  test('appVersion coincide con la versión de pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull);
    expect(appVersion, match!.group(1));
  });
}
