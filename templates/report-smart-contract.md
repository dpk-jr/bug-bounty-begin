# [Jenis Bug] pada [Kontrak/Fungsi] memungkinkan [Dampak]

<!-- Contoh: Unbacked Outgoing Flow via Callback pada ContractX memungkinkan Pengurasan Reserve -->

## Ringkasan

<!-- 2–3 kalimat: celah apa, di kontrak/fungsi mana, dan dampak finansialnya. -->

## Aset Terdampak

- **Program / Repo:** `owner/repo` (commit `...`)
- **Kontrak & Fungsi:** `src/NamaKontrak.sol::namaFungsi()` (baris X–Y)
- **Chain / Alamat Deployed (jika live):** Ethereum / Optimism / Base (`0x...`)

## Severity

- **Rating:** Low / Medium / High / Critical
- **CVSS / Klasifikasi Program:** `...`
- **Kategori:** Reentrancy / Accounting Mismatch / Access Control / Oracle / Logic (`CWE-XXX`)

## Detail Teknis (Root Cause)

<!-- Jelaskan kenapa celah terjadi dan sertakan potongan kode relevan (tandai baris bermasalah). -->

```solidity
// potongan kode yang bermasalah
```

## Langkah Reproduksi

1. Jalankan fork lokal atau test setup dari repo target.
2. ...
3. Amati state / saldo akhir setelah eksekusi.

## Bukti (PoC — Foundry)

Simpan ke `test/ExploitPoC.t.sol` dan jalankan:

```bash
forge test --mt test_ExploitPoC -vvv
```

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Test } from "forge-std/Test.sol";

contract ExploitPoCTest is Test {
    function setUp() public {
        // Setup fork / kontrak target (tanpa memalsukan state/admin)
    }

    function test_ExploitPoC() public {
        // Langkah eksploit dan assertion dampak nyata
    }
}
```

## Dampak

<!-- Jelaskan siapa yang dirugikan, berapa dana yang terancam, dan apakah modal serangan realistis (mis. flash loan). -->

## Rekomendasi Perbaikan

```diff
- // baris lama yang bermasalah
+ // baris perbaikan yang disarankan
```

## Catatan

- Pengujian hanya dijalankan di local fork (`anvil` / `forge test`), tidak menyentuh jaringan produksi.
