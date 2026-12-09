import 'package:flutter/foundation.dart' show TargetPlatform;

// Satu-satunya tempat alamat server SubsTrack ditentukan (tugas B.2.1).

/// Alamat server dari `--dart-define`, misalnya:
/// `flutter run --dart-define=API_BASE_URL=http://172.20.10.3:8080`.
///
/// Nilainya ditempel saat build, bukan dibaca saat aplikasi berjalan. Tanpa
/// `--dart-define` isinya string kosong.
const String apiBaseUrlFromDefine = String.fromEnvironment('API_BASE_URL');

/// Awalan semua endpoint API. `/actuator/health` berada di luar awalan ini.
const String apiPathPrefix = '/api/v1';

/// Alamat dasar server tanpa [apiPathPrefix] dan tanpa `/` di akhir.
///
/// Urutan: [fromDefine] bila terisi; selain itu emulator Android memakai
/// `10.0.2.2` (alamat Mac dari dalam emulator) dan platform lain, termasuk
/// iOS Simulator, memakai `localhost`. [fromDefine] hanya diisi test; aplikasi
/// selalu memakai [apiBaseUrlFromDefine].
String apiBaseUrl(
  TargetPlatform platform, {
  String fromDefine = apiBaseUrlFromDefine,
}) {
  final url = fromDefine.trim().isNotEmpty
      ? fromDefine.trim()
      : switch (platform) {
          TargetPlatform.android => 'http://10.0.2.2:8080',
          _ => 'http://localhost:8080',
        };
  return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
