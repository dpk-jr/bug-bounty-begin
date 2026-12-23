#!/usr/bin/env bash
# install-tools.sh — memasang tools recon yang dipakai scripts/recon.sh.
#
# Pemakaian:
#   ./scripts/install-tools.sh             # tools inti
#   ./scripts/install-tools.sh --seclists  # + wordlist SecLists (~1 GB)

set -Eeuo pipefail

log()  { printf '\033[1;34m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

WITH_SECLISTS=0
[[ "${1:-}" == "--seclists" ]] && WITH_SECLISTS=1

# --- paket sistem -----------------------------------------------------------
if have apt-get; then
  log "Memasang paket sistem (curl, jq, git, nmap)..."
  sudo apt-get update -qq
  sudo apt-get install -y -qq curl jq git nmap >/dev/null
else
  warn "apt-get tidak ada — pasang curl, jq, git, nmap secara manual."
fi

# --- tools Go ---------------------------------------------------------------
if ! have go; then
  warn "Go belum terpasang. Instal dari https://go.dev/dl/ lalu jalankan ulang."
  exit 1
fi

GO_TOOLS=(
  "github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"
  "github.com/projectdiscovery/httpx/cmd/httpx@latest"
  "github.com/projectdiscovery/katana/cmd/katana@latest"
  "github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"
  "github.com/lc/gau/v2/cmd/gau@latest"
  "github.com/ffuf/ffuf/v2@latest"
)

for pkg in "${GO_TOOLS[@]}"; do
  log "go install $pkg"
  go install "$pkg" || warn "Gagal memasang $pkg"
done

GOBIN="$(go env GOPATH)/bin"
case ":$PATH:" in
  *":$GOBIN:"*) ;;
  *)
    warn "$GOBIN belum ada di PATH. Tambahkan ke ~/.bashrc:"
    echo "    export PATH=\"\$PATH:$GOBIN\""
    export PATH="$PATH:$GOBIN"
    ;;
esac

if have nuclei; then
  log "Memperbarui template nuclei..."
  nuclei -update-templates -silent || warn "Gagal update template nuclei"
fi

# --- SecLists (opsional) ----------------------------------------------------
if [[ "$WITH_SECLISTS" -eq 1 ]]; then
  DEST="$HOME/tools/SecLists"
  if [[ -d "$DEST" ]]; then
    log "SecLists sudah ada di $DEST"
  else
    log "Mengunduh SecLists ke $DEST ..."
    mkdir -p "$(dirname "$DEST")"
    git clone --depth 1 https://github.com/danielmiessler/SecLists.git "$DEST"
  fi
fi

log "Selesai. Cek versi:"
for t in subfinder httpx katana nuclei gau ffuf; do
  if have "$t"; then printf '    %-10s OK\n' "$t"; else printf '    %-10s TIDAK ADA\n' "$t"; fi
done
