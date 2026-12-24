#!/usr/bin/env bash
# new-target.sh — membuat folder kerja untuk program bug bounty baru.
#
# Pemakaian: ./scripts/new-target.sh <nama-program> [--web3]

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME=""
MODE="web"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --web3) MODE="web3" ;;
    -h|--help)
      echo "Pemakaian: $0 <nama-program> [--web3]"
      exit 0
      ;;
    -*)
      echo "[x] Opsi tidak dikenal: $1"
      echo "Pemakaian: $0 <nama-program> [--web3]"
      exit 1
      ;;
    *)
      if [[ -n "$NAME" ]]; then
        echo "Pemakaian: $0 <nama-program> [--web3]"
        exit 1
      fi
      NAME="$1"
      ;;
  esac
  shift
done

if [[ -z "$NAME" ]]; then
  echo "Pemakaian: $0 <nama-program> [--web3]"
  exit 1
fi
[[ "$NAME" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "[x] Nama hanya boleh huruf, angka, titik, '-', '_'"; exit 1; }

DIR="$ROOT/targets/$NAME"
[[ ! -e "$DIR" ]] || { echo "[x] Sudah ada: $DIR"; exit 1; }

mkdir -p "$DIR/reports"
TODAY="$(date +%Y-%m-%d)"

render() { sed -e "s/{{PROGRAM}}/$NAME/g" -e "s/{{DATE}}/$TODAY/g" "$1"; }

render "$ROOT/templates/program-notes.md" > "$DIR/notes.md"
render "$ROOT/templates/recon-notes.md"   > "$DIR/recon-notes.md"
if [[ "$MODE" == "web3" ]]; then
  cp "$ROOT/checklists/smart-contract-testing.md" "$DIR/checklist.md"
else
  cp "$ROOT/checklists/web-testing.md" "$DIR/checklist.md"
fi

cat > "$DIR/scope.txt" <<'EOF'
# Salin aset IN-SCOPE dari halaman program, satu per baris.
#   *.example.com   -> semua subdomain (apex tidak termasuk)
#   example.com     -> host persis
EOF

cat > "$DIR/out-of-scope.txt" <<'EOF'
# Salin aset OUT-OF-SCOPE dari halaman program. Entri di sini selalu menang.
#   blog.example.com
#   *.internal.example.com
EOF

cat > "$DIR/config.env" <<'EOF'
# Sesuaikan dengan aturan program!
RATE=5                         # maksimum request per detik
HEADER=""                      # contoh: "X-Bug-Bounty: username-kamu"
KATANA_DEPTH=3                 # kedalaman crawling
EOF

echo "[+] Folder kerja ($MODE) dibuat: $DIR"
echo "    Berikutnya:"
echo "    1. Lengkapi $DIR/notes.md (scope & aturan program)"
if [[ "$MODE" == "web3" ]]; then
  echo "    2. Clone repo kontrak ke $DIR/contracts/ dan ikuti $DIR/checklist.md"
  echo "    3. Gunakan templates/report-smart-contract.md saat melapor"
else
  echo "    2. Isi $DIR/scope.txt, out-of-scope.txt, dan config.env"
  echo "    3. ./scripts/recon.sh targets/$NAME"
fi
