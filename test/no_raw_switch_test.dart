import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/features tidak memakai Switch bawaan; pakai AppSwitch', () {
    final pattern = RegExp(r'\bSwitch(\.adaptive)?\(|SwitchListTile');
    final offenders = <String>[];
    for (final file in Directory('lib/features').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) offenders.add('${file.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}
