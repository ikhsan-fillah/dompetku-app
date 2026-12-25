# Tema Dune: peta pengerjaan

Dune adalah tema pilihan (Profil > Tema). Bawaannya tetap Tally klasik.
**Prototipe dan kanvas menjadi acuan (keputusan 23 Desember 2026).** Komponen
yang ada di desain tetapi belum ada di app ditambahkan ke app; daftar, aturan
hitung, dan urutan kerjanya ada di
[`docs/rencana-widget-dune.md`](rencana-widget-dune.md). Fitur app yang tidak
tergambar di desain tetap dipertahankan.

## Aturan

1. Halaman Dune adalah berkas tampilan terpisah dan memakai controller yang sama
   dengan halaman klasik. Hitungan dan query baru ditulis di service atau
   repository bersama, tidak pernah di berkas tampilan, supaya halaman klasik
   mendapat data, isian, dan tombol yang sama.
2. `AppearanceBuilder` memilih tampilan. Halaman Dune dibungkus `DuneScope`.
   Tema global tetap `AppTheme.light`.
3. Lembar lama yang belum punya versi Dune dibuka dengan
   `classicContext(context)`, supaya warnanya tidak tercampur. `AppDialog`,
   `AppToast`, dan menu tahan FAB sudah menyesuaikan sendiri.
4. Blur asli paling banyak dua per halaman. Panel lain memakai `DunePanel`.
5. Gambar dari poster film (`private: true`) tidak masuk repo publik.
   `DuneImage` menggantinya dengan gurun bila berkasnya tidak ada.
6. Berkas font jangan dinamai `Manrope-*.ttf`: `google_fonts` ikut memakainya di
   halaman klasik.

## Bahan yang sudah ada

| Kebutuhan | Pakai |
|---|---|
| Kerangka halaman, panel, kaca | `DunePage`, `DunePanel`, `DuneGlass` |
| Navigasi bawah | `DuneNavBar` (parameter sama dengan `AppBottomNav`) |
| Tombol, tombol ikon, chip | `DuneButton`, `DuneIconButton`, `DuneChip` |
| Baris daftar, judul bagian, batang | `DuneRow`, `DuneSectionTitle`, `DuneMeter` |
| Kosong dan galat | `DuneMessage` |
| Lembar bawah | `showDuneSheet` |
| Jam pasir dan bejana air | `DuneFrames.hourglass`, `DuneFrames.vessel` |
| Gerak latar dan perpindahan halaman | `DuneDrift`, `DuneDepthTransition` |
| Tulisan | `DuneText`; `DuneMark` hanya di atas foto gelap |
| Ikon dan warna kategori | `DuneCategory` |

`DuneDepthTransition` baru dipasang di `/profile-cover`. Pasang per rute saat
halaman tujuannya sudah punya versi Dune.

## Urutan dan peta halaman

Nomor 1 sampai 4 **selesai**. Tab Transaksi dan Anggaran, pemilih periode, dan
formulir transaksi masih klasik saat Dune dipilih.

| # | Halaman klasik | Gambar (`DuneArt`) | Catatan |
|---|---|---|---|
| 1 | `splash/pages/splash_page.dart` | `wormPoster` | Selesai: `dune_splash_view.dart` |
| 2 | `shell/pages/main_shell_page.dart` | | Selesai. Menu FAB tetap Foto Struk dan Input Manual |
| 3 | `home/pages/home_page.dart` | `wormGiant`, `desert` | Selesai: `dune_home_page.dart`. Tanpa spanduk "Belanja lewat batas" karena tidak ada di repo |
| 4 | `profile/pages/profile_page.dart` | `coverGold`, `coverFaces` | Selesai: `dune_profile_page.dart`. Sampul diatur di `/profile-cover` (`dune_cover_page.dart`, `ProfileCoverService`) |
| 5 | `transaction/pages/transaction_list_page.dart` | `desert` | Pertahankan Urutkan & saring serta geser Edit/Hapus |
| 6 | `transaction/widgets/transaction_form_sheet.dart` | | |
| 7 | `budget/views/budget_page.dart` | `desertBlur`, jam pasir | Pesan lewat batas tampil di halaman ini, bukan halaman sendiri |
| 8 | `goals/pages/goals_page.dart` | `desertNightBlur`, bejana | Setor, Ambil, Edit. Tanpa riwayat setoran |
| 9 | `drafts/pages/drafts_page.dart` | `desertNight`, `moonLarge` | |
| 10 | `report/views/report_page.dart` | `desertBlur` | |
| 11 | `category/pages/category_manage_page.dart` | `desertBlur` | Ikon favorit bulan (Malam) atau matahari (Siang) |
| 12 | `recurring/pages/recurring_page.dart` | `desertDay` | |
| 13 | `recap/pages/monthly_recap_page.dart` | `hall`, `moonLarge`, `sandTexture` | 9 kartu; kartu batas harian hanya bila batasnya ada |
| 14 | `recap/pages/yearly_recap_page.dart` | `moonLarge`, `desertNight`, `moonrise` | 8 kartu |
| 15 | `receipt/views/receipt_review_page.dart` | `desertBlur` | Tanpa daftar barang: parser belum membacanya |
| 16 | `backup/pages/backup_page.dart` | `desertNightBlur` | Berkas `.tally` saja |
| 17 | `autodetect/pages/auto_detect_page.dart` | `desertBlur` | Satu sakelar "Simpan otomatis", tanpa sakelar per aplikasi |
| 18 | `auth/pages/biometric_unlock_page.dart`, `pin_unlock_page.dart` | `moonrise` | |

## Digambar 23 Desember 2026, belum dikerjakan

Dikerjakan setelah halaman di tabel di atas: `login_page`, `pin_create_page`,
`biometric_setup_page`, `category_detail_page`, `category_form_sheet`,
`budget_form_page`, `budget_archive_page`, `goal_sheets`, `recurring_add_sheet`,
`recaps_page`, `period_picker_sheet`, `sort_filter_sheet`, `app_date_picker`,
dan keadaan memuat, kosong, dan galat. Gambarnya ada di kanvas, halaman Dune
Malam dan Dune Siang.

Aturan antar tema: tata letak, gambar, ikon, gerak, dan rupa angka boleh berbeda
total; data, isian form, dan tombol yang tersedia harus sama. Ikon garis pengganti
emoji tujuan tabungan hanya rupa, datanya tetap emoji.

Kontras kaca di desain sudah diperkuat (dasar lebih pekat, tepi lebih tegas).
`DuneGlass` dan `DunePanel` masih memakai nilai lama dan perlu disamakan.

Catatan "tanpa" pada tabel di atas menggambarkan keadaan sekarang. Yang sudah
masuk `rencana-widget-dune.md` ikut dikerjakan bersama halamannya.
