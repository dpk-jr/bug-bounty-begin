# Alur Kerja Bug Bounty

Panduan langkah demi langkah dari persiapan hingga laporan dibayar.

---

## 0. Prinsip Dasar

- **Hanya uji target yang mengizinkan** — program resmi di HackerOne, Bugcrowd,
  Intigriti, YesWeHack, atau VDP / `security.txt` perusahaan.
- **Patuhi aturan program** — scope, larangan, rate limit, safe harbor.
- **Jangan merusak** — tanpa DoS, tanpa menghapus/mengubah data user lain,
  ambil data seminimal mungkin untuk bukti.

---

## 1. Persiapan Skill & Tools

**Dasar:** HTTP (method, header, cookie, status code), browser & Same-Origin
Policy, CORS, Linux, DNS, membaca JavaScript, sedikit Python/Bash, OWASP Top 10
& OWASP API Top 10.

| Kategori      | Tools                                    |
|---------------|------------------------------------------|
| Proxy         | Burp Suite, Caido                        |
| Subdomain     | subfinder, amass, crt.sh                 |
| Probing       | httpx, naabu, nmap                       |
| Crawling/URL  | katana, gau, waybackurls                 |
| Fuzzing       | ffuf, feroxbuster + SecLists             |
| Template scan | nuclei                                   |
| JS analysis   | LinkFinder, SecretFinder, DevTools       |

**Latihan legal:** PortSwigger Web Security Academy, TryHackMe, HackTheBox,
OWASP Juice Shop, DVWA.

---

## 2. Memilih Program

- Pemula: mulai dari **VDP** atau program dengan **scope luas** (`*.domain.com`).
- Hindari program besar yang sudah dipanen ribuan hunter.
- Lihat statistik: response time, rata-rata bounty, jumlah laporan resolved.
- **Fokus 1–2 program secara mendalam.**

→ Buat folder kerja: `./scripts/new-target.sh nama-program`

---

## 3. Baca Scope & Policy

Catat di `targets/<program>/notes.md`:

- ✅ In-scope (domain, app mobile, API)
- ❌ Out-of-scope
- ❌ Jenis bug yang tidak diterima (self-XSS, missing header, dll.)
- ⚙️ Aturan teknis (rate limit, header wajib, akun test)

→ Isi `scope.txt`, `out-of-scope.txt`, `config.env`.

---

## 4. Recon

**Pasif:** subfinder, crt.sh, Google dorking (`site:target.com ext:php`),
GitHub dorking (`"target.com" api_key`), Wayback Machine.

**Aktif (dalam batas):** httpx untuk host hidup, katana untuk crawling.

→ `./scripts/recon.sh targets/<program>`

**Pemetaan aplikasi:** pakai aplikasi seperti user biasa dengan proxy aktif.
Pahami role (user/admin/owner) dan objek (ID order, user, file). Baca file JS
untuk endpoint tersembunyi.

---

## 5. Testing

**Berbasis fitur (paling produktif):**

| Fitur                    | Uji                                        |
|--------------------------|--------------------------------------------|
| Endpoint dengan ID       | IDOR / BOLA                                |
| Role / permission        | Broken Access Control                      |
| Login / reset password   | Account takeover, OTP bypass               |
| Input yang ditampilkan   | XSS                                        |
| URL / redirect / webhook | Open redirect, SSRF                        |
| Query database           | SQL Injection                              |
| Upload file              | Ekstensi berbahaya, SVG XSS, traversal     |
| Pembayaran / kupon       | Business logic, race condition             |
| OAuth / SSO              | redirect_uri, state                        |
| Subdomain mati           | Subdomain takeover                         |
| API                      | Mass assignment, excessive data exposure   |

**Scanner hanya pembantu** — hasil nuclei wajib diverifikasi manual.

→ Lihat [checklists/web-testing.md](../checklists/web-testing.md)

---

## 6. Verifikasi & Ukur Dampak

1. Reproducible secara konsisten?
2. In-scope & bukan jenis yang dikecualikan?
3. Dampak nyata apa? ("membaca alamat semua user", "ambil alih akun tanpa interaksi")
4. Bisa di-chain? (open redirect + OAuth → account takeover)
5. Hitung CVSS 3.1/4.0 atau Bugcrowd VRT.

⚠️ Bukti secukupnya — gunakan data akun sendiri, lalu berhenti.

---

## 7. Menulis Laporan

Gunakan [templates/report.md](../templates/report.md): judul jelas, ringkasan,
severity + CVSS, langkah reproduksi, PoC (request/response, screenshot/video),
dampak, rekomendasi perbaikan.

---

## 8. Setelah Submit

- Status triage: *Triaged*, *Duplicate*, *Informative*, *N/A*, *Needs more info*.
- Balas cepat & sopan, jangan spam.
- Duplicate itu normal — jadikan pelajaran.
- Tidak setuju severity? Argumentasi berbasis dampak / minta mediasi platform.
- Resolved → bounty → (opsional) retest.
- **Jangan disclose** sebelum diizinkan program.

---

## 9. Ringkasan

```
Belajar & lab → Pilih program → Baca scope/policy → Recon
→ Pahami aplikasi → Testing manual (+tools) → Verifikasi & dampak
→ Laporan → Komunikasi triage → Bounty → Evaluasi & ulangi
```

## 10. Kebiasaan Hunter Sukses

- Catat semuanya (repo ini!).
- Baca writeup: HackerOne Hacktivity, Medium #bugbounty, Pentester Land.
- Pantau aset & fitur baru target.
- Konsisten — bounty pertama bisa butuh berminggu-minggu sampai berbulan-bulan.
