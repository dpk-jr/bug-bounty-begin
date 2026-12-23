#!/usr/bin/env bash
# new-target.sh — membuat folder kerja untuk program bug bounty baru.
#
# Pemakaian: ./scripts/new-target.sh <nama-program>

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="${1:-}"

if [[ -z "$NAME" || "$NAME" == "-h" || "$NAME" == "--help" ]]; then
  echo "Pemakaian: $0 <nama-program>"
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
cp "$ROOT/checklists/web-testing.md" "$DIR/checklist.md"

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

echo "[+] Folder kerja dibuat: $DIR"
echo "    Berikutnya:"
echo "    1. Isi $DIR/scope.txt dan out-of-scope.txt"
echo "    2. Sesuaikan $DIR/config.env"
echo "    3. Lengkapi $DIR/notes.md"
echo "    4. ./scripts/recon.sh targets/$NAME"
