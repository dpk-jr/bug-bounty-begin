# 🐞 bug-bounty-begin

Starter kit bug bounty untuk pemula: dokumentasi alur kerja, template catatan &
laporan, checklist testing, dan skrip recon otomatis yang **menghormati scope
dan rate limit**.

> [!WARNING]
> Gunakan hanya pada target yang **secara resmi mengizinkan** pengujian
> (program bug bounty / VDP) dan patuhi aturan masing-masing program.
> Pengujian tanpa izin dapat melanggar hukum (mis. UU ITE).

## 📁 Struktur

```
.
├── docs/
│   ├── alur-kerja.md            # Penjelasan detail alur kerja bug bounty
│   └── case-studies/
│       └── superfluid-optimism-2026.md  # Bedah exploit & contoh bug report Superfluid (2026)
├── checklists/
│   └── web-testing.md           # Checklist pengujian aplikasi web/API
├── templates/
│   ├── program-notes.md         # Catatan per program (scope, aturan, akun test)
│   ├── recon-notes.md           # Catatan hasil recon & pemetaan aplikasi
│   └── report.md                # Template laporan bug
├── scripts/
│   ├── install-tools.sh         # Instal tools recon (Go + apt)
│   ├── new-target.sh            # Buat folder kerja untuk program baru
│   ├── recon.sh                 # Pipeline recon otomatis (scope-aware)
│   └── lib/scope.sh             # Fungsi filter scope
└── targets/                     # Folder kerja per program (DI-IGNORE git)
    └── example/                 # Contoh konfigurasi
```

## 🚀 Mulai cepat

```bash
# 1. Instal tools (sekali saja)
./scripts/install-tools.sh

# 2. Buat folder kerja untuk program baru
./scripts/new-target.sh nama-program

# 3. Isi scope sesuai halaman program
$EDITOR targets/nama-program/scope.txt
$EDITOR targets/nama-program/out-of-scope.txt
$EDITOR targets/nama-program/config.env     # rate limit & header wajib

# 4. Jalankan recon
./scripts/recon.sh targets/nama-program            # recon dasar
./scripts/recon.sh targets/nama-program --nuclei   # + scan nuclei (medium+)
```

Hasil tersimpan di `targets/nama-program/recon/<timestamp>/` beserta
`summary.md`.

## 🎯 Format scope

`scope.txt` dan `out-of-scope.txt` berisi satu entri per baris:

| Entri            | Arti                                                  |
|------------------|-------------------------------------------------------|
| `*.example.com`  | Semua subdomain `example.com` (apex **tidak** termasuk) |
| `example.com`    | Hanya host `example.com` persis                        |
| `# komentar`     | Diabaikan                                              |

Out-of-scope **selalu menang**: host yang cocok dengan `out-of-scope.txt` akan
dibuang dari seluruh tahap aktif (httpx, katana, nuclei).

## ⚙️ Konfigurasi (`config.env`)

```bash
RATE=5                                  # request/detik maksimum
HEADER="X-Bug-Bounty: username-kamu"    # header wajib dari program (opsional)
KATANA_DEPTH=3                          # kedalaman crawling
```

## 🔄 Alur kerja singkat

```
Belajar & lab → Pilih program → Baca scope/policy → Recon → Pahami aplikasi
→ Testing manual (+tools) → Verifikasi & dampak → Laporan → Triage → Bounty
```

Penjelasan lengkap: [docs/alur-kerja.md](docs/alur-kerja.md)
Studi kasus (smart contract & contoh bug report): [docs/case-studies/superfluid-optimism-2026.md](docs/case-studies/superfluid-optimism-2026.md)

## 🔒 Privasi

Folder `targets/` (kecuali `targets/example/`) **di-ignore oleh git** karena
berisi data recon dan draft laporan yang tidak boleh dipublikasikan sebelum
ada izin disclosure dari program. Repo ini publik, jadi jangan menambahkan data target secara paksa (`git add -f`).
