#!/usr/bin/env bash
# Menjalankan SubsTrack di HP asli dengan alamat server = IP Mac saat ini
# (tugas B.2.1). IP dibaca ulang setiap kali dijalankan karena berubah-ubah di
# hotspot; IP tidak pernah disimpan di repo.
#
# Pemakaian (dari folder mana pun):
#   ./scripts/run_device.sh              # flutter run debug
#   ./scripts/run_device.sh --release    # argumen lain diteruskan ke flutter run
set -euo pipefail

ip="$(ipconfig getifaddr en0 2>/dev/null || true)"
if [[ -z "$ip" ]]; then
  ip="$(ipconfig getifaddr en1 2>/dev/null || true)"
fi
if [[ -z "$ip" ]]; then
  echo "IP Mac tidak ditemukan di en0 maupun en1." >&2
  echo "Pastikan Mac tersambung ke Wi-Fi atau hotspot yang sama dengan HP." >&2
  exit 1
fi

url="http://${ip}:8080"
echo "Alamat server SubsTrack: ${url}"

cd "$(dirname "$0")/.."
exec flutter run --dart-define=API_BASE_URL="${url}" "$@"
