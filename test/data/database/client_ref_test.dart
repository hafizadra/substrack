import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/client_ref.dart';

void main() {
  test('22 karakter, cocok dengan pola clientRef server', () {
    for (var i = 0; i < 200; i++) {
      final ref = generateClientRef();
      expect(ref, hasLength(clientRefLength));
      expect(ref, matches(RegExp(r'^[A-Za-z0-9_-]{1,64}$')));
    }
  });

  test('tidak memakai padding =', () {
    expect(generateClientRef(random: Random(1)), isNot(contains('=')));
  });

  test('setiap panggilan menghasilkan nilai berbeda', () {
    final refs = {for (var i = 0; i < 1000; i++) generateClientRef()};
    expect(refs, hasLength(1000));
  });

  test('sumber acak yang sama menghasilkan nilai yang sama', () {
    expect(
      generateClientRef(random: Random(7)),
      generateClientRef(random: Random(7)),
    );
  });
}
