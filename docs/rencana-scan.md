# Rencana interaksi scan struk dan riwayat e-wallet (Fase 8)

Dokumen rencana saja. Tidak ada kode yang diubah. Dibuat 17 Des 2026. Data paket diambil dari API pub.dev pada tanggal itu (versi, tanggal rilis, tag platform, lisensi, poin). Hal yang tidak bisa saya pastikan ditandai **(verifikasi)**.

## 1. Kondisi sekarang (dibaca dari kode)

- Foto diambil lewat `image_picker` (`receipt_image_picker.dart`, sumber kamera atau galeri). Tidak ada pratinjau kamera langsung.
- OCR di perangkat: `google_mlkit_text_recognition` (terkunci `^0.17.1` di `pubspec.yaml`), aksara Latin. `MlKitReceiptTextRecognizer.recognize` hanya mengembalikan `result.text`; posisi blok dan baris dibuang.
- `ReceiptParser.parse(text)` menghasilkan satu `ParsedReceipt` (merchant, tanggal, total). Hasilnya hanya usulan untuk `ReceiptReviewPage` (690 baris), yang harus dikonfirmasi pengguna.
- Teks mentah tidak disimpan.

## 2. Pilihan A: animasi pasca-ambil dari data yang sudah ada (layak, usaha kecil sampai sedang)

Tanpa paket baru. Setelah foto diambil: tampilkan foto, lalu gambar kotak teks yang posisinya nyata, orb pembaca yang berubah jadi centang, lalu masuk ke "Periksa struk".

- Syarat: `ReceiptTextRecognizer` perlu metode baru yang mengembalikan blok atau baris beserta `boundingBox` (dan `cornerPoints` bila ada). `google_mlkit_text_recognition` menyediakan `RecognizedText.blocks`, `TextBlock.boundingBox`, `TextBlock.cornerPoints` **(verifikasi nama anggota di versi yang terkunci, 0.17.x, dan di 1.0.x bila nanti naik versi)**. Koordinat ada di ruang piksel gambar, jadi perlu dipetakan ke ukuran gambar yang tampil (memperhitungkan orientasi EXIF).
- Animasi: kotak muncul bertahap per baris (±30 ms), orb sebagai `CustomPainter`. Tanpa gradien (aturan desain). Instan bila `disableAnimations`.
- Batas jujur: kotaknya mengikuti teks yang terdeteksi, bukan tepi kertas. Ini bukan "bingkai yang menyesuaikan kertas miring".
- Risiko: rendah. Bagian yang diuji: pemetaan koordinat (murni, bisa diuji unit) dan jalur kegagalan (OCR kosong tetap ke jalur lama).

## 3. Pilihan B: bingkai 4 titik yang mengikuti kertas (butuh paket baru, risiko sedang sampai tinggi)

Ada dua jalur. Dua-duanya butuh paket baru dan keputusan pengguna.

**B1. Pemindai dokumen siap pakai.** UI deteksi tepi, luruskan, dan potong dikerjakan pustaka; aplikasi hanya menerima gambar hasil.

| Paket | Versi (rilis) | Platform di pub.dev | Lisensi | Catatan |
|---|---|---|---|---|
| `google_mlkit_document_scanner` | 0.7.2 (10 Nov 2026) | android, ios | MIT | 160/160 poin. Nama API ML Kit Document Scanner, **(verifikasi apakah Google menyediakannya di iOS; seingat saya sumber Google hanya menyebut Android)**. |
| `cunning_document_scanner` | 3.1.0 (8 Nov 2026) | android, ios | MIT | 160/160 poin, ±97 rb unduhan/30 hari. Cara kerja per platform **(verifikasi)**. |
| `flutter_doc_scanner` | 0.0.21 (9 Jul 2026) | banyak platform | MIT | Versi masih 0.0.x; poin 140/160. |
| `edge_detection` | 1.1.3 (17 Okt 2023) | android, ios | Apache-2.0 | Terakhir dirilis 2023; ±438 unduhan/30 hari; **tidak disarankan**. |

Konsekuensi: UI pemindai milik pustaka, jadi animasi bingkai tidak bisa kita desain sendiri dan akan terlihat berbeda dari Paper & Ink. **(verifikasi)** apakah butuh Google Play Services dan seberapa besar tambahan ukuran APK; saya tidak mengukurnya.

**B2. Pratinjau kamera sendiri + deteksi tepi.** `camera` 0.12.2 (27 Okt 2026, BSD-3, android/ios/web, 150/160 poin) memberi pratinjau dan frame. Deteksi 4 titik kertas butuh pemrosesan gambar (mis. OpenCV via FFI atau implementasi sendiri) yang belum ada di repo, dan penyaringan jitter agar bingkai tidak bergetar. Usaha terbesar dan risiko performa di HP kelas bawah. Saya belum menilai paket pengolah gambar mana yang cocok **(verifikasi)**.

Catatan versi: `camera` 0.12.2 dan `google_mlkit_text_recognition` 1.0.3 mensyaratkan Dart `^3.12` dan Flutter `>=3.44`, sedangkan `pubspec.yaml` repo memakai Dart `^3.10.8`. Paket-paket itu hanya bisa dipakai bila toolchain dinaikkan; versi lama yang kompatibel belum saya periksa **(verifikasi)**.

## 4. Impor riwayat e-wallet atau QRIS (banyak baris) (eksperimental)

Gagasan: tangkapan layar riwayat dari satu aplikasi e-wallet atau bank berisi banyak baris, masing-masing nama, nominal, dan waktu. Hasilnya daftar transaksi dengan centang per baris, dan penanda "Sudah ada" bila nominal + waktu + nama cocok dengan transaksi yang tersimpan.

- Pendekatan: parser baru (misalnya `LedgerParser`) terpisah dari `ReceiptParser`, karena `ReceiptParser` mengasumsikan satu struk dengan satu total. Kelompokkan baris OCR berdasarkan posisi vertikal (butuh blok dari Pilihan A), lalu tafsirkan pola per baris.
- Risiko akurasi: setiap aplikasi menata riwayat berbeda (urutan nama/nominal, format tanggal, tanda minus, huruf bukan Latin). Satu parser umum hampir pasti salah di sebagian aplikasi; perlu aturan per aplikasi atau konfirmasi pengguna per baris.
- Syarat bukti: kumpulan teks OCR nyata (hasil tangkapan layar milik pengguna sendiri) sebagai fixture test. Tanpa itu akurasinya tidak bisa diklaim.
- Penanda "Sudah ada" butuh kueri pencocokan ke transaksi yang ada; toleransi waktu perlu diputuskan.
- Tandai fiturnya eksperimental di UI sampai ada fixture dari beberapa aplikasi.

## 5. Rekomendasi urutan

1. **Pilihan A** dulu: murni data yang ada, risiko rendah, langsung memberi kesan hidup pada alur scan.
2. **Impor riwayat (Bagian 4)** sebagai eksperimen kecil setelah A, dimulai dari satu aplikasi yang pengguna paling sering pakai dan fixture-nya sudah dikumpulkan.
3. **Pilihan B** terakhir, hanya bila pengguna menganggap bingkai mengikuti kertas sepadan dengan paket baru, kenaikan ukuran, dan UI pemindai yang berbeda gaya. B1 lebih murah dari B2.

Perkiraan usaha (penilaian saya, bukan pengukuran): A sekitar satu fase kecil; Bagian 4 satu fase sedang dengan risiko akurasi; B1 satu fase sedang dengan risiko kompatibilitas toolchain; B2 beberapa fase.

## 6. Keputusan yang dibutuhkan dari pemilik aplikasi

- Lanjut ke Pilihan A?
- Apakah impor riwayat e-wallet dikerjakan, dan aplikasi mana yang jadi sasaran pertama (beserta contoh tangkapan layar milikmu sendiri sebagai fixture)?
- Bingkai mengikuti kertas: B1, B2, atau tidak sama sekali?
- Boleh menaikkan toolchain Flutter/Dart bila paket yang dipilih mensyaratkannya?
