#!/usr/bin/env bash
# recon.sh — pipeline recon yang patuh scope & rate limit.
#
# Pemakaian:
#   ./scripts/recon.sh <folder-target> [--nuclei] [--passive-only]
#
# Folder target harus berisi:
#   scope.txt          (wajib)  daftar aset in-scope
#   out-of-scope.txt   (opsional)
#   config.env         (opsional) RATE, HEADER, KATANA_DEPTH
#
# Tahapan:
#   1. Baca scope            -> roots.txt
#   2. Subdomain pasif       -> subs.txt (in-scope), subs_excluded.txt
#   3. Probing host hidup    -> httpx.txt, live.txt          (aktif)
#   4. Kumpulkan URL         -> urls.txt, params.txt, js.txt (aktif + arsip)
#   5. Nuclei (opsional)     -> nuclei.txt                   (aktif)
#   6. Ringkasan             -> summary.md

set -Eeuo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=lib/scope.sh
source "$SCRIPT_DIR/lib/scope.sh"

log()  { printf '\033[1;34m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
count() { if [[ -f "$1" ]]; then wc -l < "$1" | tr -d ' '; else echo 0; fi; }

usage() {
  sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

trap 'warn "Gagal di baris $LINENO: $BASH_COMMAND"' ERR

# ---------------------------------------------------------------- argumen ---
TARGET_DIR=""
RUN_NUCLEI=0
PASSIVE_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --nuclei)       RUN_NUCLEI=1 ;;
    --passive-only) PASSIVE_ONLY=1 ;;
    -h|--help)      usage 0 ;;
    -*)             warn "Opsi tidak dikenal: $1"; usage 1 ;;
    *)              [[ -z "$TARGET_DIR" ]] || usage 1; TARGET_DIR="$1" ;;
  esac
  shift
done
[[ -n "$TARGET_DIR" ]] || usage 1
[[ -d "$TARGET_DIR" ]] || die "Folder target tidak ditemukan: $TARGET_DIR"
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"
SCOPE_FILE="$TARGET_DIR/scope.txt"
OOS_FILE="$TARGET_DIR/out-of-scope.txt"
[[ -f "$SCOPE_FILE" ]] || die "scope.txt tidak ada di $TARGET_DIR"

# ---------------------------------------------------------------- config ----
RATE=5
HEADER=""
KATANA_DEPTH=3
# shellcheck disable=SC1091
[[ -f "$TARGET_DIR/config.env" ]] && source "$TARGET_DIR/config.env"
[[ "$RATE" =~ ^[0-9]+$ && "$RATE" -ge 1 ]] || die "RATE harus bilangan bulat >= 1 (sekarang: $RATE)"
[[ "$KATANA_DEPTH" =~ ^[0-9]+$ ]] || die "KATANA_DEPTH harus bilangan bulat"
HEADER_ARGS=()
[[ -n "$HEADER" ]] && HEADER_ARGS=(-H "$HEADER")
CONCURRENCY=$(( RATE < 10 ? RATE : 10 ))

OUT="$TARGET_DIR/recon/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
log "Output: $OUT"
log "Rate limit: $RATE req/detik | Header: ${HEADER:-<tidak ada>}"

# ------------------------------------------------------- 1. baca scope ------
IN_RE="$OUT/.in_scope.re"
OUT_RE="$OUT/.out_scope.re"
scope_patterns "$SCOPE_FILE" > "$IN_RE"
if [[ -f "$OOS_FILE" ]]; then scope_patterns "$OOS_FILE" > "$OUT_RE"; else : > "$OUT_RE"; fi
[[ -s "$IN_RE" ]] || die "scope.txt kosong atau tidak valid — berhenti (fail-closed)."

scope_roots "$SCOPE_FILE" > "$OUT/roots.txt"
scope_exact "$SCOPE_FILE" > "$OUT/.exact.txt"
log "Scope: $(count "$IN_RE") pola in-scope, $(count "$OUT_RE") pola out-of-scope, $(count "$OUT/roots.txt") root wildcard"

# ------------------------------------------------ 2. subdomain pasif --------
RAW="$OUT/.raw_hosts.txt"
: > "$RAW"
if [[ -s "$OUT/roots.txt" ]]; then
  if have subfinder; then
    log "subfinder (pasif)..."
    subfinder -dL "$OUT/roots.txt" -all -silent >> "$RAW" 2>/dev/null || warn "subfinder gagal"
  else
    warn "subfinder tidak terpasang — lewati (jalankan scripts/install-tools.sh)"
  fi

  if have curl && have jq; then
    log "crt.sh (pasif)..."
    while IFS= read -r root; do
      curl -fsS --max-time 90 "https://crt.sh/?q=%25.${root}&output=json" 2>/dev/null \
        | jq -r '.[].name_value' 2>/dev/null >> "$RAW" \
        || warn "crt.sh gagal untuk $root"
      sleep 2
    done < "$OUT/roots.txt"
  else
    warn "curl/jq tidak ada — lewati crt.sh"
  fi
fi
cat "$OUT/.exact.txt" >> "$RAW"

normalize_hosts < "$RAW" > "$OUT/all_hosts.txt"
filter_hosts "$IN_RE" "$OUT_RE" < "$OUT/all_hosts.txt" | sort -u > "$OUT/subs.txt"
comm -23 "$OUT/all_hosts.txt" "$OUT/subs.txt" > "$OUT/subs_excluded.txt"
log "Host in-scope: $(count "$OUT/subs.txt") | dibuang (out-of-scope/tidak cocok): $(count "$OUT/subs_excluded.txt")"

# ------------------------------------------------ 3. probing host hidup -----
if [[ "$PASSIVE_ONLY" -eq 0 && -s "$OUT/subs.txt" ]]; then
  # Pastikan ini httpx milik ProjectDiscovery, bukan CLI httpx Python.
  if have httpx && httpx -h 2>&1 | grep -q -- '-tech-detect'; then
    log "httpx (aktif, ${RATE} req/s)..."
    httpx -l "$OUT/subs.txt" -silent -nc -rl "$RATE" -t "$CONCURRENCY" \
      -sc -title -td -ip ${HEADER_ARGS[@]+"${HEADER_ARGS[@]}"} -o "$OUT/httpx.txt" >/dev/null 2>&1 \
      || warn "httpx gagal"
    awk '{print $1}' "$OUT/httpx.txt" 2>/dev/null | sort -u > "$OUT/live.txt" || true
    log "Host hidup: $(count "$OUT/live.txt")"
  else
    warn "httpx (ProjectDiscovery) tidak terpasang — lewati probing"
  fi
fi

# ------------------------------------------------ 4. kumpulkan URL ----------
URLS_RAW="$OUT/.urls_raw.txt"
: > "$URLS_RAW"

# 4a. Arsip (pasif — tidak menyentuh server target)
if have gau; then
  log "gau (arsip, pasif)..."
  if [[ -s "$OUT/roots.txt" ]]; then
    gau --subs --threads 2 < "$OUT/roots.txt" >> "$URLS_RAW" 2>/dev/null || warn "gau gagal (roots)"
  fi
  if [[ -s "$OUT/.exact.txt" ]]; then
    gau --threads 2 < "$OUT/.exact.txt" >> "$URLS_RAW" 2>/dev/null || warn "gau gagal (host persis)"
  fi
else
  warn "gau tidak terpasang — lewati URL arsip"
fi

# 4b. Crawling (aktif) — hanya pada host hidup, tetap di FQDN yang sama
if [[ "$PASSIVE_ONLY" -eq 0 && -s "$OUT/live.txt" ]]; then
  if have katana; then
    log "katana (aktif, depth $KATANA_DEPTH, ${RATE} req/s)..."
    katana -list "$OUT/live.txt" -silent -nc -jc -d "$KATANA_DEPTH" -fs fqdn \
      -rl "$RATE" -c "$CONCURRENCY" ${HEADER_ARGS[@]+"${HEADER_ARGS[@]}"} >> "$URLS_RAW" 2>/dev/null \
      || warn "katana gagal"
  else
    warn "katana tidak terpasang — lewati crawling"
  fi
fi

filter_urls "$IN_RE" "$OUT_RE" < "$URLS_RAW" | sort -u > "$OUT/urls.txt"
grep -E '\?[^=]+=' "$OUT/urls.txt" > "$OUT/params.txt" || true
grep -Ei '\.js(\?|$)' "$OUT/urls.txt" > "$OUT/js.txt" || true
grep -Ei '\.(json|xml|bak|old|sql|zip|tar|gz|env|conf|config|ya?ml|log|txt)(\?|$)' \
  "$OUT/urls.txt" > "$OUT/interesting.txt" || true
log "URL: $(count "$OUT/urls.txt") | berparameter: $(count "$OUT/params.txt") | JS: $(count "$OUT/js.txt")"

# ------------------------------------------------ 5. nuclei (opsional) ------
if [[ "$RUN_NUCLEI" -eq 1 && "$PASSIVE_ONLY" -eq 0 && -s "$OUT/live.txt" ]]; then
  if have nuclei; then
    log "nuclei (medium+, tanpa template dos/intrusive, ${RATE} req/s)..."
    nuclei -l "$OUT/live.txt" -silent -nc -severity medium,high,critical \
      -etags dos,intrusive -rl "$RATE" -c "$CONCURRENCY" -bs "$CONCURRENCY" \
      ${HEADER_ARGS[@]+"${HEADER_ARGS[@]}"} -o "$OUT/nuclei.txt" >/dev/null 2>&1 || warn "nuclei gagal"
    log "Temuan nuclei: $(count "$OUT/nuclei.txt") (WAJIB verifikasi manual!)"
  else
    warn "nuclei tidak terpasang — lewati"
  fi
fi

# ------------------------------------------------ 6. ringkasan --------------
rm -f "$RAW" "$URLS_RAW"
{
  echo "# Ringkasan Recon — $(basename "$TARGET_DIR")"
  echo
  echo "- **Waktu:** $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "- **Mode:** $([[ $PASSIVE_ONLY -eq 1 ]] && echo pasif saja || echo pasif + aktif)$([[ $RUN_NUCLEI -eq 1 ]] && echo ' + nuclei')"
  echo "- **Rate limit:** $RATE req/detik"
  echo "- **Header:** ${HEADER:-–}"
  echo
  echo "| File | Jumlah | Keterangan |"
  echo "|------|-------:|------------|"
  echo "| roots.txt | $(count "$OUT/roots.txt") | Root domain dari wildcard scope |"
  echo "| subs.txt | $(count "$OUT/subs.txt") | Host in-scope |"
  echo "| subs_excluded.txt | $(count "$OUT/subs_excluded.txt") | Host dibuang (out-of-scope) |"
  echo "| live.txt | $(count "$OUT/live.txt") | Host HTTP hidup |"
  echo "| httpx.txt | $(count "$OUT/httpx.txt") | Status, judul, teknologi, IP |"
  echo "| urls.txt | $(count "$OUT/urls.txt") | Semua URL in-scope |"
  echo "| params.txt | $(count "$OUT/params.txt") | URL berparameter (kandidat XSS/SQLi/IDOR/SSRF) |"
  echo "| js.txt | $(count "$OUT/js.txt") | File JavaScript (analisis endpoint/secret) |"
  echo "| interesting.txt | $(count "$OUT/interesting.txt") | Ekstensi menarik |"
  echo "| nuclei.txt | $(count "$OUT/nuclei.txt") | Temuan nuclei (verifikasi manual) |"
  echo
  echo "## Langkah berikutnya"
  echo
  echo "1. Tinjau \`httpx.txt\` — cari panel admin, staging, teknologi lama."
  echo "2. Analisis \`js.txt\` untuk endpoint API tersembunyi."
  echo "3. Uji \`params.txt\` secara manual mengikuti \`checklists/web-testing.md\`."
  echo "4. Catat temuan di \`recon-notes.md\`."
} > "$OUT/summary.md"

log "Selesai. Ringkasan: $OUT/summary.md"
