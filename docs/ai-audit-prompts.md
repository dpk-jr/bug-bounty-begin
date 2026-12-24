# Panduan Prompt AI untuk Berburu Bug Smart Contract

Prompt generik seperti *"Audit kontrak ini dan cari semua bug"* hampir selalu
hanya menghasilkan temuan receh atau *false positive*. Bug High/Critical di Smart
Contract umumnya berupa **pelanggaran invariant** atau **ketidakcocokan asumsi**
antar-fungsi.

Gunakan alur **4 tahap berurutan** berikut saat memakai AI untuk menelusuri
codebase yang belum diketahui bug-nya.

---

## Tahap 1 — Peta Sistem & Invariant (Jangan langsung cari bug)

Paksa AI memahami *aturan main* dan niat desain proyek lebih dulu.

```text
Baca kontrak berikut beserta README/spesifikasinya (jika ada):
[tempel kode / sebutkan file kontrak + README]

Jangan dulu mencari bug. Lakukan 4 hal ini saja:
1. Jelaskan aliran dana (aset masuk, tersimpan di mana, keluar lewat fungsi apa).
2. Daftar semua actor & privilege (owner, user biasa, keeper, callback, dll).
3. Ekstrak semua INVARIANT dan janji desain dari README maupun komentar kode
   (contoh: "biaya 1% tidak bisa dilewati", "total reserve >= total supply",
   "app tidak boleh mengirim stream melebihi kredit/saldo").
4. Tandai semua titik eksternal: fungsi `payable`, callback/hook,
   `try/catch`, transfer token langsung, dan panggilan antar-kontrak.
```

---

## Tahap 2 — Cari Bug per Kategori Spesifik (Satu Alur per Prompt)

Jika repo besar, jalankan prompt ini **satu fitur/alur dalam satu waktu**
(misalnya alur deposit/withdraw dulu, lalu alur likuidasi/callback):

```text
Berdasarkan peta & invariant di atas, periksa setiap fungsi eksternal/publik
dan callback pada alur [sebutkan fitur/file] terhadap pola berikut.
Untuk SETIAP dugaan celah, wajib sertakan:
(a) Invariant yang dilanggar,
(b) Call trace baris per baris, dan
(c) Kenapa guard/modifier yang ada tidak menghentikannya.

Fokuskan pencarian pada:
1. Accounting mismatch:
   - Pencampuran `msg.value` dengan `balanceOf(address(this))`.
   - Donasi/transfer token langsung ke kontrak yang merusak rasio share/reward.
2. Callback, hook, & jalur "non-revert" (terminasi/likuidasi/emergency):
   - Jika cek ditunda ke akhir callback, apakah cabang non-revert (`try/catch`,
     jail, skip) tetap meninggalkan efek state baru yang berbahaya?
3. State & urutan eksekusi:
   - State dibaca sebelum di-update, atau snapshot/cache yang basi.
4. Edge case token & matematika:
   - Rounding ke 0 (dust amount), desimal berbeda (6 vs 8 vs 18), token
     fee-on-transfer/rebasing, atau unsafe casting (`uint256` -> `int96`).
5. Privilege & parameter input:
   - Parameter dari user/admin tanpa batas atas yang memecah akuntansi.

Abaikan temuan yang hanya bisa dilakukan owner tanpa jalur eksternal atau
hanya optimasi gas/gaya kode.
```

---

## Tahap 3 — Prompt "Triager Skeptis" (Filter False Positive)

Sebelum menyimpulkan sesuatu valid, suruh AI membantah temuannya sendiri:

```text
Bertindaklah sebagai triager Immunefi/Sherlock yang sangat ketat dan ingin
menolak laporan ini. Periksa kembali kandidat temuan berikut:
[tempel kandidat bug dari Tahap 2]

Cari semua alasan mengapa bug ini MUNGKIN TIDAK VALID:
1. Apakah ada pengecekan di kontrak pemanggil, library, atau modifier yang terlewat?
2. Apakah syarat pre-condition-nya realistis di mainnet?
3. Apakah penyerang benar-benar mendapat keuntungan ekonomi (profit > gas/modal)
   atau menyebabkan kerugian/pembekuan dana permanen pada user/protokol?
4. Apakah perilaku ini "by design" atau masuk out-of-scope standar
   (admin rug, lack of liquidity, butuh token tidak didukung)?

Berikan kesimpulan jujur: VALID atau FALSE POSITIVE, beserta alasannya.
```

---

## Tahap 4 — Tulis PoC Foundry (`forge test`) untuk Pembuktian

```text
Tulis unit test Foundry (`*.t.sol`) lengkap yang menguji skenario eksploit ini
terhadap kontrak asli (gunakan `forge-std/Test.sol` dan setup dari repo).
Test harus membuktikan dampak nyata secara terukur (mis. `assertGt(profit, 0)`
atau `assertLt(reserveAfter, totalSupply)`).
Jangan pakai mock yang mengubah logika kontrak target.
```

---

## Aturan Praktis

1. **Selalu sertakan README/spec:** tanpa tahu niat desain developer, AI tidak
   bisa membedakan mana fitur dan mana bug logika.
2. **Sertakan kontrak induk & library:** banyak celah bersembunyi di kontrak
   yang dipanggil (host, router, library), bukan di satu file saja.
3. **Wajib jalankan `forge test` sendiri:** jangan pernah mengirim laporan hasil
   AI tanpa membuktikannya di Foundry/local fork.
