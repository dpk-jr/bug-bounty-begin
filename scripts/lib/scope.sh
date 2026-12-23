#!/usr/bin/env bash
# lib/scope.sh — fungsi bantu untuk membaca file scope dan memfilter host/URL.
#
# Format file scope (satu entri per baris):
#   *.example.com   -> semua subdomain example.com (apex TIDAK termasuk)
#   example.com     -> hanya host example.com persis
#   api.*.example.com -> '*' di tengah = tepat satu label
#   # komentar      -> diabaikan
#
# Prinsip: FAIL-CLOSED. Jika scope kosong / tidak valid, tidak ada host yang lolos.

# Membersihkan entri scope: hapus komentar, spasi, skema URL, path, port, titik akhir.
_scope_entries() {
  local file="$1"
  [[ -f "$file" ]] || return 0
  sed -e 's/#.*//' -e 's/[[:space:]]//g' "$file" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E -e 's#^[a-z]+://##' -e 's#/.*$##' -e 's#:[0-9]+$##' -e 's#\.$##' \
    | grep -v '^$' || true
}

# Validasi satu entri; tulis peringatan ke stderr bila tidak valid.
_scope_valid() {
  local entry="$1"
  if [[ ! "$entry" =~ ^[a-z0-9*._-]+$ ]] || [[ "$entry" == "*" ]] || [[ "$entry" != *.* ]]; then
    printf '[!] Entri scope diabaikan (tidak valid): %s\n' "$entry" >&2
    return 1
  fi
}

# Cetak pola regex (ERE) per baris untuk dipakai dengan `grep -Ef`.
scope_patterns() {
  local file="$1" entry re
  while IFS= read -r entry; do
    _scope_valid "$entry" || continue
    re="${entry//./\\.}"
    if [[ "$re" == \*\\.* ]]; then
      # Wildcard di depan: satu label atau lebih
      re="([a-z0-9_-]+\\.)+${re#\*\\.}"
    fi
    # Wildcard di tengah: tepat satu label
    re="${re//\*/[a-z0-9_-]+}"
    printf '^%s$\n' "$re"
  done < <(_scope_entries "$file")
}

# Cetak root domain dari entri wildcard depan (*.example.com -> example.com).
scope_roots() {
  local file="$1" entry base
  while IFS= read -r entry; do
    _scope_valid "$entry" 2>/dev/null || continue
    if [[ "$entry" == \*.* ]]; then
      base="${entry#\*.}"
      [[ "$base" == *"*"* ]] || printf '%s\n' "$base"
    fi
  done < <(_scope_entries "$file") | LC_ALL=C sort -u
}

# Cetak host persis (entri tanpa wildcard).
scope_exact() {
  local file="$1" entry
  while IFS= read -r entry; do
    _scope_valid "$entry" 2>/dev/null || continue
    [[ "$entry" == *"*"* ]] || printf '%s\n' "$entry"
  done < <(_scope_entries "$file") | LC_ALL=C sort -u
}

# Normalisasi daftar host dari stdin: lowercase, buang '*.', titik akhir, entri aneh.
normalize_hosts() {
  tr '[:upper:]' '[:lower:]' \
    | sed -E -e 's/[[:space:]]//g' -e 's/^\*\.//' -e 's/\.$//' \
    | grep -E '^[a-z0-9_-]+(\.[a-z0-9_-]+)+$' \
    | LC_ALL=C sort -u || true
}

# Filter host dari stdin: lolos jika cocok in-scope DAN tidak cocok out-of-scope.
# $1 = file pola in-scope, $2 = file pola out-of-scope (boleh kosong/tidak ada)
filter_hosts() {
  local in_re="$1" out_re="${2:-}"
  if [[ ! -s "$in_re" ]]; then
    cat >/dev/null   # fail-closed
    return 0
  fi
  if [[ -n "$out_re" && -s "$out_re" ]]; then
    grep -Ef "$in_re" | grep -vEf "$out_re" || true
  else
    grep -Ef "$in_re" || true
  fi
}

# Filter URL dari stdin berdasarkan host-nya. Argumen sama dengan filter_hosts.
filter_urls() {
  local in_re="$1" out_re="${2:-}" urls allowed
  urls="$(mktemp)"; allowed="$(mktemp)"
  grep -E '^https?://' > "$urls" || true

  awk -F/ '{h=tolower($3); sub(/^.*@/,"",h); sub(/:[0-9]*$/,"",h); print h}' "$urls" \
    | LC_ALL=C sort -u | filter_hosts "$in_re" "$out_re" > "$allowed"

  if [[ -s "$allowed" ]]; then
    awk -F/ 'NR==FNR {ok[$0]=1; next}
             {h=tolower($3); sub(/^.*@/,"",h); sub(/:[0-9]*$/,"",h); if (h in ok) print}' \
      "$allowed" "$urls"
  fi
  rm -f "$urls" "$allowed"
}
