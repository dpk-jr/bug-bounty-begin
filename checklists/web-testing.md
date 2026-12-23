# Checklist Pengujian Web & API

Gunakan **dua akun test (A & B)** dan Burp/Caido aktif. Centang yang sudah dites
di file catatan target (salin checklist ini ke `targets/<program>/`).

## 1. Recon & Pemetaan

- [ ] Subdomain enumerasi (pasif) & filter scope
- [ ] Host hidup + teknologi (httpx)
- [ ] Crawl & URL historis (katana, gau/wayback)
- [ ] Analisis file JS: endpoint tersembunyi, API key, feature flag
- [ ] Dokumentasi API publik (`/swagger`, `/openapi.json`, `/graphql`)
- [ ] Versi API lama (`/v1/` vs `/v2/`)
- [ ] Gunakan semua fitur sebagai user normal, simpan history proxy

## 2. Autentikasi

- [ ] Username/email enumeration (pesan error / waktu respons berbeda)
- [ ] Reset password: token dapat ditebak, tidak kedaluwarsa, bocor di Referer
- [ ] Host header injection pada link reset password
- [ ] OTP/2FA: bypass via response manipulation, brute force tanpa limit, reuse
- [ ] Session tidak di-invalidate setelah logout / ganti password
- [ ] OAuth: `redirect_uri` manipulasi, `state` hilang, account linking
- [ ] JWT: `alg:none`, secret lemah, signature tidak divalidasi

## 3. Otorisasi (sumber bounty terbesar)

- [ ] **IDOR/BOLA**: ganti ID objek milik B dengan sesi A (GET/PUT/DELETE)
- [ ] ID di body JSON, header, path, query — semua diuji
- [ ] Vertical: user biasa memanggil endpoint admin
- [ ] Multi-tenant: akses data organisasi lain
- [ ] Mass assignment: tambahkan `role`, `is_admin`, `org_id`, `price`
- [ ] Fitur yang dihapus di UI tetapi endpoint masih aktif

## 4. Injection

- [ ] XSS reflected / stored / DOM (cek konteks: HTML, atribut, JS, URL)
- [ ] SQL injection (error, boolean, time-based) — **non-destruktif**
- [ ] SSTI (`{{7*7}}`, `${7*7}`)
- [ ] Command injection pada fitur yang memproses file / host
- [ ] NoSQL injection (`{"$ne": null}`)
- [ ] CRLF / header injection

## 5. Server-side Request

- [ ] SSRF: webhook, import dari URL, avatar URL, PDF/HTML export
- [ ] Cek akses ke metadata cloud **hanya untuk bukti minimal**
- [ ] Open redirect (berguna untuk chain OAuth / SSRF)
- [ ] XXE pada upload XML/SVG/DOCX

## 6. File Upload

- [ ] Ekstensi berbahaya / double extension / content-type spoof
- [ ] SVG / HTML upload → stored XSS
- [ ] Path traversal di nama file
- [ ] File disajikan dari domain utama (bukan sandbox domain)

## 7. Business Logic

- [ ] Harga/kuantitas negatif atau desimal
- [ ] Kupon/voucher dipakai berulang
- [ ] **Race condition** (Burp Repeater: send group in parallel)
- [ ] Melewati langkah dalam alur multi-step (checkout, verifikasi)
- [ ] Limit fitur (paket gratis vs berbayar) dapat dilewati

## 8. Konfigurasi & Infrastruktur

- [ ] Subdomain takeover (CNAME ke layanan tidak terklaim)
- [ ] CORS: origin arbitrer + `Access-Control-Allow-Credentials: true`
- [ ] File sensitif terekspos (`.git/`, `.env`, backup, `debug`)
- [ ] Bucket cloud publik (S3/GCS/Azure) milik target
- [ ] Panel admin / dashboard monitoring terbuka

## 9. Sebelum Melapor

- [ ] Dapat direproduksi konsisten
- [ ] Aset in-scope & jenis bug tidak dikecualikan
- [ ] Dampak nyata dijelaskan; coba chain untuk menaikkan dampak
- [ ] CVSS dihitung
- [ ] Bukti minimal, tanpa menyimpan data user lain
- [ ] Laporan memakai `templates/report.md`
