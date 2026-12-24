# Checklist Pengujian Smart Contract (EVM / Solidity)

Uji **hanya di fork lokal** (`anvil` / `forge test`), jangan pernah menyerang
mainnet atau testnet publik. Gunakan spesifikasi/README proyek sebagai acuan
invariant.

## 1. Pemetaan Awal & Invariant

- [ ] Baca README, docs, dan komentar arsitektur untuk daftar invariant
- [ ] Petakan seluruh alur dana (deposit, swap, klaim, likuidasi, withdraw)
- [ ] Daftar semua role & privilege (owner, guardian, keeper, operator, user)
- [ ] Tandai semua titik eksternal: fungsi `payable`, callback, hook, `try/catch`
- [ ] Jalankan static analyzer (`slither .` / `aderyn .`) untuk pemetaan cepat

## 2. Akuntansi & Balance Mismatch

- [ ] Pencampuran `msg.value` dengan `balanceOf(address(this))`
- [ ] **Donation / inflation attack**: transfer token langsung ke vault/pool
      untuk mengacaukan rasio share atau harga awal (ERC-4626 first-depositor)
- [ ] State accounting internal tidak sinkron dengan saldo token aktual
- [ ] Double-counting collateral, deposit, atau klaim reward

## 3. Callback, Hook & Reentrancy

- [ ] Callback/hook (ERC-721/1155, ERC-777, flash loan, swap, custom callback)
- [ ] **Cross-function & cross-contract reentrancy** (fungsi berbeda yang
      membaca state lama sebelum selesai di-update)
- [ ] **Read-only reentrancy**: fungsi `view` (seperti harga share/LP) dibaca
      kontrak lain saat state di tengah eksekusi
- [ ] **Jalur non-revert (`try/catch`, jail, liquidation):** apakah kegagalan atau
      hukuman di akhir callback membiarkan efek state baru tetap aktif?

## 4. Access Control & Upgradeability

- [ ] Fungsi sensitif tanpa modifier (`onlyOwner`, role check) atau salah cek
- [ ] **Proxy & initialization:** `initialize()` bisa dipanggil ulang atau
      implementation contract belum di-initialize
- [ ] Signature replay: tidak ada `nonce`, `chainId`, `deadline`, atau domain
      separator EIP-712 (`ecrecover` mengembalikan `address(0)` bila invalid!)
- [ ] Admin/governance parameter tanpa batas atas/bawah yang bisa merusak pool

## 5. Matematika, Token & Oracle

- [ ] Pembulatan (*rounding*): selalu cek apakah pembulatan ke 0 menguntungkan
      penyerang (*dust amount* berulang)
- [ ] **Desimal berbeda:** token 6 desimal (`USDC`/`USDT`), 8 (`WBTC`), 18 (`ETH`)
- [ ] Token non-standar: fee-on-transfer, rebasing, return boolean kosong (`USDT`),
      blacklist (`USDC`) menyebabkan DoS penarikan/likuidasi
- [ ] Unsafe casting (`uint256` → `uint128`/`int96`) yang memotong nilai
- [ ] **Oracle:** memakai harga spot AMM (`getReserves`/`slot0`) yang bisa
      dimanipulasi lewat flash loan, atau tidak mengecek harga basi (*stale price*)

## 6. MEV, Swap & Cross-Chain / Bridge

- [ ] Swap / harvest tanpa proteksi *slippage* (`minAmountOut = 0` / `1`) atau
      tanpa `deadline` (`block.timestamp`)
- [ ] Front-running / sandwich attack pada deposit, reward, atau likuidasi
- [ ] **Bridge / cross-chain:** replay pesan/deposit, verifikasi tanda tangan
      validator duplikat, dana tersangkut saat pesan gagal di chain tujuan

## 7. Sebelum Melapor (Immunefi / Sherlock / Code4rena)

- [ ] Aset benar-benar deployed / masuk daftar scope program (bukan mock/test)
- [ ] Tidak termasuk kategori out-of-scope (admin-only tanpa jalur eksternal,
      lack of liquidity, 51% attack)
- [ ] **PoC `forge test` berjalan bersih** di local fork dan membuktikan profit
      atau kerusakan nyata (`assertGt` / `assertEq`)
- [ ] Sertakan saran perbaikan (*mitigation diff*) — sering wajib untuk Critical
- [ ] Gunakan [templates/report-smart-contract.md](../templates/report-smart-contract.md)
