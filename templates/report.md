# [Jenis Bug] pada [Endpoint/Fitur] memungkinkan [Dampak]

<!-- Contoh judul: IDOR pada /api/v2/orders/{id} memungkinkan membaca detail order user lain -->

## Ringkasan

<!-- 2–3 kalimat: apa bug-nya, di mana, dan apa akibatnya. -->

## Aset Terdampak

- **URL / Endpoint:** `https://`
- **Parameter:** ``
- **Aset di scope program:** `*.example.com`

## Severity

- **Rating:** Low / Medium / High / Critical
- **CVSS 3.1:** `X.X` — `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:N/I:N/A:N`
- **Kategori (VRT/CWE):** `CWE-XXX`

## Langkah Reproduksi

1. Login sebagai akun A (`attacker@...`).
2. ...
3. Kirim request berikut:

```http
GET /path HTTP/1.1
Host: target.example.com
Authorization: Bearer <token_akun_A>
```

4. Perhatikan response:

```http
HTTP/1.1 200 OK
...
```

## Bukti (PoC)

- Screenshot / video: `lampiran-1.png`
- Request/response lengkap terlampir.

## Dampak

<!-- Jelaskan skenario serangan realistis: siapa penyerangnya, apa yang bisa
dicapai, berapa banyak user terdampak, data apa yang terekspos. -->

## Rekomendasi Perbaikan

<!-- Saran singkat & spesifik, mis. validasi kepemilikan objek di sisi server. -->

## Catatan

- Pengujian hanya menggunakan akun milik saya sendiri.
- Tidak ada data user lain yang disimpan / disebarkan.
- Waktu pengujian: YYYY-MM-DD HH:MM (UTC)
