# Istilah, Tools, & Sumber Riset Web3

Catatan ringkas konsep yang paling sering muncul saat membaca dan mengaudit
Smart Contract (EVM / Solidity).

---

## Istilah Inti

- **Callback:** Fungsi di kontrak penerima yang otomatis "dipanggil balik" oleh
  protokol di tengah transaksi (mis. `onERC721Received`, `uniswapV3SwapCallback`,
  atau `afterAgreementTerminated` di Superfluid). Rawan karena eksekusi berpindah
  ke kontrak luar saat state utama belum sepenuhnya selesai di-update.
- **Hook:** Titik kait *sebelum* (`before...`) atau *sesudah* (`after...`) aksi
  inti (mis. Uniswap v4 hooks, ERC-777 `tokensToSend`/`tokensReceived`) agar
  logika tambahan bisa disisipkan tanpa mengubah kontrak inti.
- **Reentrancy:** Kontrak eksternal memanggil masuk kembali ke kontrak target
  sebelum panggilan pertama selesai memperbarui state. Varian yang sering lolos
  `nonReentrant` adalah *cross-function*, *cross-contract*, dan *read-only
  reentrancy* (membaca fungsi `view` saat state sedang tidak konsisten).
- **Invariant:** Aturan dasar sistem yang **harus selalu benar** dalam kondisi
  apa pun (contoh: *"total reserve >= total wrapped supply"* atau *"untuk masuk
  LP, user wajib membayar biaya 1%"*). Bug High/Critical hampir selalu melanggar
  invariant.
- **`msg.value` vs `balanceOf(address(this))`:** `msg.value` hanya menghitung
  ETH yang dikirim dalam panggilan saat itu, sedangkan `balanceOf(this)`
  menghitung seluruh saldo kontrak termasuk transfer langsung dari luar.
  Mencampur keduanya memicu bypass biaya atau *donation attack*.
- **Non-revert Path (`try/catch`, jail):** Jalur yang sengaja tidak boleh
  `revert` agar sistem likuidasi/penutupan tidak macet. Memberi status hukuman
  (`jail`) atau menelan error di akhir **tidak membatalkan** perubahan state yang
  sudah telanjur ditulis sebelumnya dalam transaksi yang sama.
- **Flash Loan:** Pinjaman tanpa jaminan dalam jumlah besar yang wajib kembali
  dalam **1 transaksi yang sama** (jika gagal kembali, transaksi otomatis
  batal). Artinya penyerang tidak butuh modal besar untuk mengeksploitasi bug
  manipulasi harga atau voting sesaat.
- **Front-running & Sandwich Attack:** Memanfaatkan visibilitas transaksi di
  *mempool* publik—mengirim transaksi sebelum atau mengapit transaksi korban
  (mis. pada swap tanpa proteksi *slippage* / `minAmountOut`).
- **Mainnet Fork (`anvil`) & `wei`:** Salinan lokal state blockchain asli untuk
  menjalankan PoC dengan aman tanpa menyentuh mainnet. Token EVM umum memakai
  18 desimal (`1e18` wei), sedangkan `USDC`/`USDT` memakai 6 desimal (`1e6`)
  dan `WBTC` memakai 8 desimal.

---

## Toolkit Smart Contract

| Kategori | Tools |
|---|---|
| Testing, fuzzing, & mainnet fork | **Foundry** (`forge`, `anvil`, `cast`, `chisel`) |
| IDE & navigasi kode | **VS Code** + ekstensi **Solidity Visual Developer** |
| Static analysis | **Slither**, **Aderyn** |
| Fuzzer lanjutan | **Medusa**, **Echidna** |
| Explorer & debugger transaksi | **Etherscan**, **Sourcify**, **Tenderly**, **Phalcon (BlockSec)** |

---

## Sumber Laporan Asli untuk Belajar

- **Immunefi Bugfix Reviews (SC/Blockchain):** https://immunefi.com/blog/bug-fix-reviews/
- **Solodit (database laporan audit Web3):** https://solodit.cyfrin.io/
- **Code4rena (laporan kontes lengkap):** https://code4rena.com/reports
- **Sherlock (kontes & isu judging):** https://audits.sherlock.xyz/contests
- **CodeHawks (ramah pemula):** https://codehawks.cyfrin.io/
- **HexBrain (indeks laporan HackerOne):** https://hexbrainai.com (`github.com/zWorldDz/hexbrainai`)
