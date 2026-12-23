# Rencana menambah komponen dari desain Dune ke app

**Tujuan:** semua komponen di prototipe dan kanvas tersedia di app, dengan data
sungguhan, sebelum dan selama halaman Dune dikerjakan.

**Cara:** tahap A menambah data dan hitungan tanpa mengubah tampilan. Tahap B
sampai E memasang tampilannya per halaman, versi Dune dan versi klasik.

**Acuan rupa:** [prototipe](https://claude.ai/artifact/Ntdzv2kJ6R1UeYPfNf9c2C),
[kanvas](https://claude.ai/artifact/URq1hcaczu8SMxrPwhVxUc).
**Peta halaman:** [`tema-dune.md`](tema-dune.md).

**Status (24 Desember 2026):** tahap A sampai E2 sudah dikerjakan di cabang
`feat/tema-dune` dan lolos tes widget di Tally klasik, Dune Malam, dan Dune
Siang (teks 100% dan 130%). Belum dicoba di HP. Yang belum ada: "langit menurut
jam" di Beranda (pemetaan jam ke gambar belum diputuskan), Tanda cacing hanya
sebagai teks di Anggaran, Rekap Dune memakai kartu lama dengan warna Dune
(tanpa gambar aula batu per kartu), dan gerak dari paket motion belum dipasang.

## Aturan umum

- Data, isian, dan tombol sama di semua tema. Tata letak, gambar, ikon, dan
  gerak boleh berbeda. Jadi setiap baris "ditambah" juga punya versi klasik.
- Uang selalu `int` rupiah. Tanggal hari memakai waktu lokal, bukan UTC.
- Hitungan ada di service murni yang menerima `now`, supaya bisa dites.
- Setiap `'...'.tr` baru punya terjemahan di `lib/core/i18n/en/`.
- Tes gagal dulu, baru kode. PR tetap draft. `pubspec.lock` tidak di-commit.
- Angka di gambar hanya contoh. Yang berlaku adalah aturan hitung di bawah.

## Yang sudah ada dan yang ditambah

Diperiksa terhadap commit `898ca75`.

| Halaman | Sudah ada di app | Ditambah |
|---|---|---|
| Beranda | saldo, pemasukan, pengeluaran, kategori, transaksi terbaru, periode, draf | sembunyikan saldo, tombol Kalender, spanduk "Belanja lewat batas", langit menurut jam (Dune saja) |
| Menu tombol tambah | Pindai struk, Catat manual | Berulang, Transfer |
| Catat | jenis, jumlah, tanggal, kategori, 7 metode, nama, catatan | 4 metode seperti kategori, aplikasi/bank berlogo, Detail tambahan melipat, "Simpan dan tambah lagi", "Simpan sebagai draf" |
| Pindai | pemindai dokumen bawaan (deteksi tepi, ambil otomatis, galeri) | tidak ada; tampilan pemindai bergambar tidak dibuat, sesuai pilihanmu |
| Periksa struk | toko, tanggal, total, kategori, tanda perlu dicek | daftar barang, "Cocok dengan jumlah barang" |
| Transaksi | cari, jenis, urutkan, kelompok per hari, geser | saringan metode, kategori, nominal, tanggal; total keluar per hari; jatah hari ini |
| Anggaran | total, per kategori, tingkat bahaya, urutkan, arsip | jatah sehari |
| Form anggaran | nama, batas, jenis, periode | penggeser batas, "Sama dengan bulan lalu" |
| Tanda cacing | pesan lewat batas di halaman Anggaran | halaman penuh: Atur ulang anggaran, Lihat transaksi |
| Draf | konfirmasi, ubah, abaikan, konfirmasi semua, urungkan | ganti kategori langsung di kartu, geser simpan/buang |
| Tabungan | tujuan, setor, ambil, target tanggal | riwayat setoran, rencana sisihkan persen per bulan, tombol ±100 ribu |
| Kalender | belum ada | halaman baru |
| Laporan | perbandingan bulan, tren batang, kategori, anggaran, toko, ekspor | Metode pembayaran, pilihan garis atau batang |
| Kategori | urutan, favorit, tambah, hapus | jumlah transaksi per kategori |
| Detail kategori | total, jumlah, urutkan | kelompok per hari, nama metode yang benar (`category_detail_page.dart:248` menampilkan nama enum mentah) |
| Berulang | total per bulan, daftar, jeda | kartu tagihan berikutnya |
| Rekap bulanan | 9 kartu, bagikan | kartu runtun mencatat |
| Profil | semua pengaturan | "Mencatat sejak", medali |
| Medali | belum ada | halaman baru, 12 medali |
| Deteksi | akses, simpan otomatis, diagnostik, baterai | sakelar dan jumlah draf per aplikasi |
| Cadangan | berkas `.tally`, pulihkan, Excel, terakhir dicadangkan | jumlah transaksi; petunjuk bahwa berkasnya bisa disimpan ke Google Drive lewat menu bagikan |

Tidak tergambar di desain tetapi wajib tetap ada: bahasa, pengingat harian dan
jamnya, notifikasi draf, sembunyikan nominal di widget, kunci otomatis, simpan
otomatis, rincian diagnostik, konfirmasi semua, ekspor, dan bagikan rekap.

## Database versi 6

`AppConstants.databaseVersion` dari 5 ke 6.

| Perubahan | Isi | Dipakai oleh |
|---|---|---|
| `transactions.payment_provider TEXT` | kunci aplikasi/bank, atau nama ketikan sendiri; `NULL` bila tidak diisi | Catat, Laporan, Transaksi |
| `drafts.payment_provider TEXT`, `drafts.note TEXT` | sama; catatan draf buatan sendiri | Simpan sebagai draf |
| `savings_goals.monthly_percent INTEGER` | 1 sampai 50, atau `NULL` | rencana sisihkan |
| tabel `goal_entries` | `id`, `goal_id`, `amount` (minus berarti ambil), `kind` (`opening`, `move`, `adjust`), `created_at` | riwayat setoran |
| tabel `no_spend_days` | `day TEXT PRIMARY KEY` (`yyyy-MM-dd`), `created_at` | Kalender, runtun |
| tabel `medals` | `key TEXT PRIMARY KEY`, `earned_at` | Medali |

- Migrasi menulis satu baris `opening` sebesar `saved_amount` untuk tiap tujuan
  yang sudah berisi. Setoran lama per tanggal tidak pernah disimpan, jadi tidak
  bisa dimunculkan kembali.
- Ketiga tabel baru masuk `BackupService.tables` setelah `savingsGoals`.
  Cadangan v5 tetap bisa dipulihkan; tujuan tanpa riwayat mendapat baris
  `opening` setelah pemulihan.
- `DraftWriter.kt` tidak berubah: kolom baru boleh `NULL`, dan aplikasi/bank
  diturunkan dari `drafts.source` saat draf dikonfirmasi.
- Nilai enum `debitCard`, `creditCard`, dan `other` tidak dihapus karena ada di
  catatan lama. Pilihannya hilang dari form, tetapi catatan lama tetap
  menampilkan dan menyimpan nilai itu selama tidak diganti.

Pengaturan baru di `SharedPrefsService`: `sembunyikanSaldo` (bool),
`metodeTerakhir` (teks `metode|penyedia`), `rekapDibuka` (daftar `yyyy-MM`
dipisah koma), `deteksiMati` (nama sumber dipisah koma, dibaca juga oleh Kotlin
dari `FlutterSharedPreferences` dengan kunci `flutter.deteksiMati`).

## Aturan hitung

| Hal | Aturan |
|---|---|
| Jatah hari ini | (batas − terpakai sebelum hari ini) ÷ sisa hari termasuk hari ini, lalu dikurangi pengeluaran hari ini. Memakai anggaran Keseluruhan yang aktif; bila tidak ada, jumlah anggaran per kategori. Tanpa anggaran, tidak tampil. Bila minus: "Lewat jatah hari ini" |
| Jatah sehari (Anggaran) | bagian sebelum dikurangi pengeluaran hari ini, tidak pernah di bawah nol |
| Isi bulan di Kalender | pengeluaran hari itu ÷ (3 × rata-rata harian bulan itu), dibatasi 0 sampai 1. Rata-rata dibagi hari yang sudah berjalan |
| Hari boros | pengeluaran ≥ 3 × rata-rata harian |
| Hari tercatat | ada transaksi, atau ditambal sebagai "tidak belanja" |
| Runtun | hari tercatat berurutan sampai hari ini; bila hari ini masih kosong, dihitung sampai kemarin |
| Tambal | hanya untuk hari yang sudah lewat, tanpa transaksi, dan tidak lebih awal dari catatan pertama. Bisa diurungkan |
| Sisihkan | persen × rata-rata pemasukan 3 bulan penuh terakhir. Hanya rencana: uang tidak berpindah sendiri, karena tabungan app tidak terhubung ke rekening |
| Metode pembayaran | hanya pengeluaran. Jumlah semua kelompok, termasuk "Tidak diisi", harus sama dengan total pengeluaran bulan itu |
| Cocok dengan jumlah barang | tampil hanya bila jumlah barang sama persis dengan total terbaca |
| Mencatat sejak | bulan dari tanggal transaksi terawal |
| Kartu runtun di Rekap | hanya bila semua hari di bulan itu tercatat, dengan jumlah hari bulan itu (28 sampai 31) |

QRIS dihitung sebagai kelompok sendiri. Aplikasi sumber dananya tidak dicatat.

### Medali

Diperiksa setelah data berubah. Yang sudah didapat tidak ditarik kembali.
"Bulan" berarti bulan penuh yang sudah selesai.

| Kunci gambar | Nama Dune | Nama klasik | Syarat |
|---|---|---|---|
| `tikus-gurun` | Tikus gurun | 30 hari beruntun | runtun 30 hari |
| `tetes-air` | Tetes pertama | Setoran pertama | satu setoran `move` positif |
| `cincin-air` | Cincin air | Tiga tujuan | 3 tujuan belum tercapai berjalan bersamaan |
| `pintu-sietch` | Penjaga sietch | Setengah jalan | satu tujuan terisi 50% |
| `maw-cacing` | Pemanggil cacing | Kembali terkendali | anggaran satu kategori lewat batas, lalu bulan berikutnya di bawah batas |
| `thumper` | Pemukul thumper | Empat tagihan | 4 aturan pengeluaran sudah pernah tercatat dan tidak punya draf tertunda |
| `bulan-kembar` | Dua bulan | Dua rekap | rekap 2 bulan berurutan dibuka |
| `pisau-kris` | Pisau kris | Penyaring draf | 10 draf dibuang |
| `kelelawar-cielago` | Kurir cielago | 50 draf | 50 draf dari notifikasi dikonfirmasi |
| `elang-gurun` | Elang gurun | Pemasukan naik | pemasukan naik 3 bulan berurutan |
| `ornitopter` | Ornitopter | Perjalanan hemat | anggaran Transportasi satu bulan selesai di bawah batas |
| `trout-pasir` | Trout pasir | Belanja turun | pengeluaran turun ≥ 20% dari bulan sebelumnya, keduanya punya minimal 10 transaksi |

Bila dua medali atau lebih didapat bersamaan, hanya satu perayaan yang tampil,
sisanya ditandai baru di halaman Medali.

## Aplikasi dan bank

Berkas `lib/core/constant/payment_provider.dart`. Kunci disimpan di database,
nama hanya untuk tampilan.

| Kunci | Nama | Metode | Sumber notifikasi |
|---|---|---|---|
| `gopay` | GoPay | eWallet | GoPay |
| `shopeepay` | ShopeePay | eWallet | ShopeePay |
| `dana` | DANA | eWallet | DANA |
| `ovo` | OVO | eWallet | OVO |
| `linkaja` | LinkAja | eWallet | LinkAja |
| `bca` | BCA | bankTransfer | BCA mobile |
| `bri` | BRI | bankTransfer | BRImo |
| `bni` | BNI | bankTransfer | BNI Mobile |
| `mandiri` | Mandiri | bankTransfer | Livin' by Mandiri |
| `jago` | Bank Jago | bankTransfer | Jago |
| `bsi` | BSI | bankTransfer | BSI Mobile |
| `blu` | blu | bankTransfer | blu by BCA |
| `seabank` | SeaBank | bankTransfer | SeaBank |
| `jenius` | Jenius | bankTransfer | Jenius |

Lingkaran logo menampilkan empat e-wallet pertama atau lima bank pertama, plus
Lainnya. Sisanya dikenali dari notifikasi, atau diketik lewat Lainnya. Logo ada
di `assets/dune/pribadi/` dan tidak ikut repo publik; tanpa berkas, lambangnya
huruf awal di atas cakram.

## Paket

Sudah dicoba `flutter pub get` bersama semua paket app: tidak ada bentrok versi.

| Paket | Versi terpasang | Untuk |
|---|---|---|
| `motor` | 1.1.0 | gerak pegas |
| `animations` | 2.2.0 | kartu membuka jadi halaman |
| `smooth_sheets` | 1.4.0 | lembar yang tingginya mengikuti isi |
| `haptic_feedback` | 0.6.5 | getar yang konsisten |

Baru resolusi versi yang dicoba, belum membangun APK. Tidak ada paket baru
untuk logo, grafik, atau kalender; semuanya memakai yang ada atau
`CustomPainter`.

## Hal yang mudah salah

Setiap baris punya tes di tugas yang disebut.

1. Memperbarui app dari v5 dengan data berisi: tidak ada catatan yang hilang dan
   total tabungan tetap (A1).
2. Memulihkan cadangan v5 di app v6, lalu membuka riwayat tabungan (A1).
3. Mengubah catatan lama bermetode kartu kredit tanpa menyentuh metodenya:
   nilainya tetap (A2).
4. Menghapus tujuan lalu Urungkan: riwayatnya ikut kembali (A3).
5. Hari terakhir periode, dan anggaran yang sudah lewat: jatah tidak membagi
   nol (A4).

## Tahap A: data dan hitungan

Tampilan belum berubah. Setiap tugas satu commit. Perintah tes:
`flutter test test/<berkas>`.

### A1. Database v6 dan cadangan

**Berkas:** ubah `core/constant/app_constant.dart`,
`core/database/database_constants.dart`, `core/database/migrations.dart`,
`features/backup/services/backup_service.dart`; tes `test/migration_v6_test.dart`,
`test/goals_backup_test.dart`.

**Menghasilkan:** `DatabaseTables.goalEntries`, `.noSpendDays`, `.medals`;
`DatabaseColumns.paymentProvider`; `Migrations.addV6(Database db)` dan
`Migrations.fillOpeningEntries(Database db)`.

- [ ] Tes `v5 ke v6 menjaga semua baris`: 1 transaksi `creditCard`, 1 tujuan
  dengan `saved_amount` 250000. Setelah naik versi, transaksi sama,
  `payment_provider` `NULL`, dan `goal_entries` berisi satu `opening` 250000.
- [ ] Tes `tujuan kosong tidak mendapat baris opening`.
- [ ] Tes `database baru dan database hasil naik versi punya kolom yang sama`
  dengan membandingkan `PRAGMA table_info` semua tabel.
- [ ] Tes `cadangan v5 dipulihkan dan riwayat terisi`; tes `cadangan v6 bolak-balik`
  mencakup tiga tabel baru.
- [ ] `addV6` dipanggil dari `onCreate` dan `onUpgrade`, aman bila kolom sudah ada
  (periksa `PRAGMA table_info`, seperti langkah v4).
- [ ] Commit `Naikkan database ke v6`.

### A2. Metode pembayaran dan penyedia

**Berkas:** buat `core/constant/payment_provider.dart`,
`features/report/services/payment_breakdown_service.dart`; ubah
`transaction_model.dart`, `draft_model.dart`, `draft_local_data_source.dart`,
`draft_controller.dart`, `auto_detect_service.dart`,
`transaction_form_controller.dart`; tes `test/payment_provider_test.dart`,
`test/payment_breakdown_test.dart`.

**Menghasilkan:**

```dart
class PaymentProvider {
  final String key, name;
  final PaymentMethod method;
  static const all = <PaymentProvider>[/* tabel di atas */];
  static PaymentProvider? byKey(String? key);
  static PaymentProvider? fromSource(String source); // 'BRImo' -> bri
  static String label(String keyOrName); // nama ketikan sendiri dikembalikan apa adanya
}
String paymentLabel(PaymentMethod? method, String? provider); // 'GoPay', 'QRIS', 'Tidak diisi'

class PaymentGroup {
  final PaymentMethod? method;
  final int count, total;
  final List<({String? provider, int count, int total})> providers;
}
List<PaymentGroup> PaymentBreakdownService.build(Iterable<TransactionModel> expenses);

// TransactionFormController
final paymentProvider = RxnString();
void choosePayment(PaymentMethod method, [String? provider]);
Future<bool> saveAsDraft();
Future<bool> saveAndAddAnother();
```

- [ ] Tes: setiap nama dari `NotificationParser` punya pasangan di `fromSource`.
- [ ] Tes: `choosePayment(qris)` mengosongkan penyedia; `choosePayment(eWallet, 'gopay')`
  menyimpan keduanya; jenis Pemasukan tetap boleh memilih metode.
- [ ] Tes: mengubah nama transaksi `creditCard` lewat form menyimpan `creditCard`.
- [ ] Tes: draf GoPay yang dikonfirmasi menjadi `eWallet` + `gopay`, baik lewat
  tombol maupun Simpan otomatis.
- [ ] Tes: jumlah `total` semua kelompok sama dengan total masukan; urutan dari
  terbesar; transaksi tanpa metode masuk kelompok `null`.
- [ ] Tes: `saveAsDraft` tanpa kategori diterima, nominal nol ditolak,
  `source` `Manual`, dan `dedupe_key` berawalan `manual:`.
- [ ] Tes: `saveAndAddAnother` mengosongkan jumlah, nama, dan catatan, tetapi
  menjaga tanggal, jenis, dan metode.
- [ ] Commit `Tambah penyedia pembayaran dan rinciannya`.

### A3. Riwayat dan rencana tabungan

**Berkas:** buat `features/goals/models/goal_entry.dart`; ubah
`goal_repository.dart`, `goals_controller.dart`, `savings_goal.dart`; tes
`test/goal_history_test.dart`.

**Menghasilkan:** `GoalRepository.move(SavingsGoal goal, int amount, {required DateTime at})`,
`Future<List<GoalEntry>> entries(int goalId)`,
`Future<({SavingsGoal goal, List<GoalEntry> entries})> remove(int id)`,
`Future<void> putBack(SavingsGoal goal, List<GoalEntry> entries)`,
`int? SavingsGoal.monthlyPercent`,
`int? monthlyPlan({required int percent, required List<int> lastIncomes})`.

- [ ] Tes: `saved_amount` selalu sama dengan jumlah `goal_entries` setelah setor,
  ambil, dan ubah tujuan (`adjust`). Setor memakai satu `db.transaction`.
- [ ] Tes: hapus lalu Urungkan mengembalikan riwayat dalam urutan yang sama.
- [ ] Tes: `monthlyPlan(percent: 16, lastIncomes: [5000000, 5000000, 5000000])`
  = 800000; daftar kosong atau semuanya nol = `null`.
- [ ] Commit `Simpan riwayat setoran tabungan`.

### A4. Jatah, kalender, dan runtun

**Berkas:** buat `features/budget/services/daily_allowance_service.dart`,
`features/calendar/services/spending_calendar_service.dart`,
`features/calendar/data/no_spend_repository.dart`; tes
`test/daily_allowance_test.dart`, `test/spending_calendar_test.dart`.

**Menghasilkan:**

```dart
class DailyAllowance { final int perDay, leftToday; }
DailyAllowance? DailyAllowanceService.compute({
  required Iterable<BudgetModel> budgets,
  required Iterable<TransactionModel> expenses,
  required DateTime now,
});

class CalendarDay {
  final DateTime date; final int spent, count;
  final double fill; final bool splurge, noSpend, canPatch;
  final TransactionModel? biggest;
}
List<CalendarDay> SpendingCalendarService.month(...);
int SpendingCalendarService.streak({required Set<DateTime> recorded, required DateTime now});
```

- [ ] Tes: batas 310000, terpakai 100000 sebelum hari ini, 21 hari tersisa, hari
  ini keluar 4000: `perDay` 10000, `leftToday` 6000.
- [ ] Tes: hari terakhir periode membagi 1; periode yang sudah selesai atau tanpa
  anggaran menghasilkan `null`; terpakai melebihi batas menghasilkan `perDay` 0
  dan `leftToday` minus.
- [ ] Tes: rata-rata 80000, hari 240000: `splurge` benar dan `fill` 1; bulan tanpa
  pengeluaran: semua `fill` 0.
- [ ] Tes: runtun tidak putus oleh hari ini yang masih kosong, putus oleh satu
  hari kosong kemarin, dan tersambung lagi setelah hari itu ditambal.
- [ ] Tes: hari depan dan hari sebelum catatan pertama tidak bisa ditambal.
- [ ] Commit `Tambah hitungan jatah harian dan kalender`.

### A5. Medali

**Berkas:** buat `features/medals/models/medal.dart`,
`features/medals/services/medal_service.dart`,
`features/medals/data/medal_repository.dart`; ubah `shared_prefs_service.dart`,
`core/services/data_refresh_service.dart` (hanya pendengar, bukan logika); tes
`test/medal_service_test.dart`.

**Menghasilkan:** `enum MedalKey` (12 nilai), `Set<MedalKey> MedalService.evaluate(MedalFacts facts)`,
`Future<List<MedalKey>> MedalRepository.award(Set<MedalKey> keys, DateTime at)`
(mengembalikan yang benar-benar baru).

- [ ] Tes per medali: satu keadaan tepat di ambang yang lolos dan satu tepat di
  bawahnya yang tidak.
- [ ] Tes: `award` dua kali tidak mengubah `earned_at` dan kali kedua
  mengembalikan daftar kosong.
- [ ] Commit `Tambah hitungan medali`.

### A6. Deteksi per aplikasi, barang struk, dan pelengkap

**Berkas:** ubah `auto_detect_settings.dart`, `auto_detect_service.dart`,
`PaymentNotificationService.kt`, `receipt_parser.dart`,
`transaction_list_service.dart`, `category_local_data_source.dart`,
`shared_prefs_service.dart`; tes `test/auto_detect_service_test.dart`,
`test/receipt_items_test.dart`, `test/transaction_filter_test.dart`.

**Menghasilkan:** `Future<Set<String>> AutoDetectSettings.getOffSources()`,
`setSourceEnabled(String source, bool on)`;
`List<ReceiptItem> ParsedReceipt.items`, `bool ParsedReceipt.itemsMatchTotal`;
`class TransactionFilter { methods, providers, categoryIds, minAmount, maxAmount, range }`
sebagai parameter `filter` tambahan `TransactionListService.build`;
`Future<Map<int, int>> CategoryRepository.transactionCounts()`.

- [ ] Tes: semua sumber menyala secara bawaan. Sumber yang dimatikan tidak membuat
  draf, tanpa memengaruhi sumber lain. GoPay satu sakelar untuk dua paketnya.
- [ ] Kotlin memeriksa `flutter.deteksiMati` setelah `PaymentParser.parse`, sebelum
  `DraftWriter.write`; hasilnya dicatat di diagnostik sebagai "dimatikan".
- [ ] Tes: struk contoh di prototipe (4 barang, total 64200) terbaca 4 barang dan
  cocok; baris TUNAI, KEMBALI, PPN, dan diskon bukan barang; total tidak cocok
  membuat `itemsMatchTotal` salah.
- [ ] Tes: saringan digabung dengan "dan" antar jenis, "atau" di dalam satu jenis;
  nominal minimal sama dengan maksimal tetap menemukan transaksinya.
- [ ] Commit `Tambah sakelar deteksi, barang struk, dan saringan`.

## Tahap B sampai E: tampilan

Dimulai dengan B0. Setiap halaman satu commit, dengan tes widget: isi tampil di
Tally klasik, Dune Malam, dan Dune Siang; teks 130% tidak meluber; versi diam
saat animasi dimatikan.

| Tahap | Halaman | Komponen baru | Butuh |
|---|---|---|---|
| B0 | Fondasi | paket baru, nilai kaca disamakan dengan desain, pegas dan getar terpusat, 5 temuan periksa kode | |
| B1 | Catat | empat metode, lingkaran logo, tombol simpan bercabang | A2 |
| B2 | Transaksi, Urutkan dan saring, Detail kategori | jatah hari ini, saringan, total per hari | A4, A6 |
| B3 | Beranda, menu tombol tambah | sembunyikan saldo, langit, spanduk, Berulang, Transfer | A4 |
| C1 | Anggaran, form, arsip, Tanda cacing | jam pasir, jatah, penggeser batas | A4 |
| C2 | Tabungan | bejana, riwayat, dial persen, Setor ±100 ribu | A3 |
| C3 | Draf | ganti kategori di kartu, geser simpan/buang | A2 |
| C4 | Kalender | fase bulan, tambal hari | A4 |
| D1 | Laporan | Metode pembayaran, garis atau batang | A2 |
| D2 | Rekap bulanan, tahunan, daftar rekap | kartu runtun, sobek amplop | A4 |
| D3 | Medali, Profil | halaman medali, "Mencatat sejak" | A5 |
| D4 | Kategori, Berulang | jumlah transaksi, tagihan berikutnya (`RecurringGenerator.nextOn`) | A6 |
| E1 | Periksa struk, Deteksi, Cadangan | daftar barang, sakelar per aplikasi | A6 |
| E2 | Kunci, PIN, layar pertama, pilih tanggal, memuat, kosong, gagal | | |

Transfer di menu tombol tambah membuka Catat dengan metode Transfer sudah
terpilih, sesuai prototipe. Bukan jenis transaksi baru, jadi memindahkan uang
antar rekening sendiri tetap tercatat sebagai pengeluaran bila disimpan begitu.

Cadangan ke Google Drive (keputusan 23 Desember 2026): tanpa login. Tombol
"Cadangkan sekarang" membuka menu bagikan Android seperti sekarang, lalu
pengguna memilih Drive. App tidak tahu tempat yang dipilih, jadi tulisannya
"berkas cadangan dibuat", bukan "tersimpan di Google Drive".

Setelah tiap tahap: APK dicoba di HP asli sebelum tahap berikutnya. Kelancaran
belum pernah diukur di HP.
