import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/config/api_config.dart';

// Tugas B.2.1: alamat server dari satu tempat (architecture.md 7.3).
void main() {
  group('tanpa --dart-define', () {
    test('emulator Android → 10.0.2.2 (alamat Mac dari dalam emulator)', () {
      expect(
        apiBaseUrl(TargetPlatform.android, fromDefine: ''),
        'http://10.0.2.2:8080',
      );
    });

    test('iOS (Simulator) → localhost', () {
      expect(
        apiBaseUrl(TargetPlatform.iOS, fromDefine: ''),
        'http://localhost:8080',
      );
    });

    test('platform lain → localhost', () {
      expect(
        apiBaseUrl(TargetPlatform.macOS, fromDefine: ''),
        'http://localhost:8080',
      );
    });
  });

  test('API_BASE_URL terisi → dipakai di semua platform', () {
    for (final platform in TargetPlatform.values) {
      expect(
        apiBaseUrl(platform, fromDefine: 'http://172.20.10.3:8080'),
        'http://172.20.10.3:8080',
      );
    }
  });

  test('spasi dan / di akhir dibuang, supaya tidak jadi //api/v1', () {
    expect(
      apiBaseUrl(TargetPlatform.iOS, fromDefine: ' http://172.20.10.3:8080/ '),
      'http://172.20.10.3:8080',
    );
  });

  test('test berjalan tanpa --dart-define', () {
    expect(apiBaseUrlFromDefine, isEmpty);
  });
}
