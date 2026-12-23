package com.fillah.dompetku

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

/// Membaca notifikasi pembayaran dari app yang dipantau. Teks diurai di sini
/// ([PaymentParser]) dan draf ditulis langsung ke database ([DraftWriter]),
/// jadi tetap tercatat walau app tidak dibuka. Bila database tidak siap, teks
/// disimpan di [PendingNotificationStore] dan diambil Dart saat app aktif.
class PaymentNotificationService : NotificationListenerService() {

    /// Sistem bisa memutus layanan pembaca notifikasi (mis. saat proses
    /// dimatikan penghemat baterai) dan tidak otomatis menyambungkannya lagi.
    /// Minta sambung ulang supaya notifikasi berikutnya tetap terbaca.
    override fun onListenerConnected() {
        super.onListenerConnected()
        NotificationDiagnostics.connection(applicationContext, "connectedAt")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        NotificationDiagnostics.connection(applicationContext, "disconnectedAt")
        requestRebindIfEnabled(applicationContext)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val packageName = sbn.packageName ?: return
        val monitored = MONITORED_PACKAGES.contains(packageName)
        NotificationDiagnostics.seen(applicationContext, packageName, monitored)
        if (!monitored) return
        val extras = sbn.notification.extras ?: return
        // Sebagian app mengisi isi notifikasi hanya di daftar baris, bukan di
        // teks utama; ambil itu bila teks utamanya kosong.
        val body = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)
            ?: extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
                ?.joinToString(" ")
        val text = listOfNotNull(
            extras.getCharSequence(Notification.EXTRA_TITLE),
            body,
        ).joinToString(" ")
        if (text.isBlank()) {
            NotificationDiagnostics.outcome(applicationContext, "teks kosong")
            return
        }
        val postTime = sbn.postTime
        val context = applicationContext
        // Diproses di thread terpisah supaya akses database tidak menahan
        // thread utama.
        worker.execute { process(context, packageName, text, postTime) }
    }

    private fun process(context: Context, packageName: String, text: String, postTime: Long) {
        val payment = PaymentParser.parse(packageName, text)
        if (payment == null) {
            NotificationDiagnostics.outcome(context, "bukan transaksi")
            return
        }
        // Sumber yang dimatikan pengguna di Deteksi: tidak dicatat, tidak
        // diantrekan, dan tidak diberitahukan ke Flutter.
        if (isSourceOff(context, payment.source)) {
            NotificationDiagnostics.outcome(context, "dimatikan")
            return
        }
        // Jalur utama: tulis draf langsung ke database, tanpa menunggu app.
        // Cadangan: bila database tidak bisa dipakai, simpan teks ke antrean
        // supaya Dart mengambilnya saat app aktif.
        val result = DraftWriter.write(context, payment, postTime)
        val label = when (result) {
            DraftWriter.Result.INSERTED -> "draf tersimpan"
            DraftWriter.Result.DUPLICATE -> "duplikat, dilewati"
            DraftWriter.Result.UNAVAILABLE -> {
                PendingNotificationStore.add(context, packageName, text, postTime)
                "database tidak siap, masuk antrean"
            }
        }
        NotificationDiagnostics.outcome(context, label)
        // Beri tahu Flutter (bila hidup) agar menyegarkan tampilan / mengambil antrean.
        PaymentNotificationBridge.emit(packageName, text, postTime)
    }

    companion object {
        /// Daftar sumber yang dimatikan disimpan Flutter di
        /// `FlutterSharedPreferences` dengan kunci `flutter.deteksiMati`
        /// (nama sumber dipisah koma).
        fun isSourceOff(context: Context, source: String): Boolean {
            val raw = context
                .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.deteksiMati", "") ?: ""
            return raw.split(",").any { it.trim() == source }
        }

        /// Apakah pengguna sudah memberi akses notifikasi ke layanan ini.
        fun isAccessEnabled(context: Context): Boolean =
            android.provider.Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            )?.contains(
                ComponentName(context, PaymentNotificationService::class.java).flattenToString(),
            ) == true

        /// Minta sistem menyambungkan lagi layanan yang diizinkan tetapi
        /// sedang terputus (mis. dimatikan penghemat baterai). Aman dipanggil
        /// berulang.
        fun requestRebindIfEnabled(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
            if (!isAccessEnabled(context)) return
            try {
                requestRebind(ComponentName(context, PaymentNotificationService::class.java))
            } catch (_: Exception) {
            }
        }

        private val worker = java.util.concurrent.Executors.newSingleThreadExecutor()

        val MONITORED_PACKAGES = setOf(
            "id.co.bca.mobile",
            "com.gojek.gopay",
            "com.gojek.app",
            "com.shopee.id",
            "id.dana",
            "id.co.bri.brimo",
            "com.jago.digitalBanking",
            "ovo.id",
            "com.telkom.mwallet",
            "id.bmri.livin",
            "src.com.bni",
            "com.bsm.activity2",
            "com.bcadigital.blu",
            "id.co.bankbkemobile.digitalbank",
            "com.btpn.dc",
        )
    }
}

object PaymentNotificationBridge {
    var sink: ((String, String, Long) -> Unit)? = null

    /// Mengembalikan false bila tidak ada pendengar, supaya pemanggil
    /// menyimpannya ke antrean.
    fun emit(packageName: String, text: String, postTime: Long): Boolean {
        val current = sink ?: return false
        current(packageName, text, postTime)
        return true
    }
}

/// Antrean notifikasi yang masuk saat app tertutup. Dibatasi jumlah (200) dan
/// umurnya (7 hari), dan dikosongkan setiap kali Dart mengambilnya.
object PendingNotificationStore {
    private const val PREFS = "tally_pending_notifications"
    private const val KEY = "items"
    private const val MAX_ITEMS = 200
    private const val MAX_AGE_MS = 7L * 24 * 60 * 60 * 1000

    @Synchronized
    fun add(context: Context, packageName: String, text: String, postTime: Long) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = load(prefs.getString(KEY, null))
        items.put(
            JSONObject()
                .put("package", packageName)
                .put("text", text)
                .put("postTime", postTime),
        )
        val trimmed = JSONArray()
        val start = maxOf(0, items.length() - MAX_ITEMS)
        for (i in start until items.length()) trimmed.put(items.get(i))
        prefs.edit().putString(KEY, trimmed.toString()).apply()
    }

    @Synchronized
    fun drain(context: Context): List<Map<String, Any>> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = load(prefs.getString(KEY, null))
        prefs.edit().remove(KEY).apply()
        val cutoff = System.currentTimeMillis() - MAX_AGE_MS
        val result = mutableListOf<Map<String, Any>>()
        for (i in 0 until items.length()) {
            val item = items.optJSONObject(i) ?: continue
            val postTime = item.optLong("postTime")
            if (postTime < cutoff) continue
            result.add(
                mapOf(
                    "package" to item.optString("package"),
                    "text" to item.optString("text"),
                    "postTime" to postTime,
                ),
            )
        }
        return result
    }

    private fun load(raw: String?): JSONArray =
        try {
            if (raw.isNullOrEmpty()) JSONArray() else JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
}

/// Catatan ringan untuk memeriksa di mana deteksi berhenti. Hanya nama paket
/// dan waktu; teks notifikasi tidak pernah dicatat.
object NotificationDiagnostics {
    private const val PREFS = "tally_notification_diagnostics"
    private const val MAX_PACKAGES = 8

    @Synchronized
    fun seen(context: Context, packageName: String, monitored: Boolean) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val recent = (prefs.getString("recent", "") ?: "")
            .split(",").filter { it.isNotEmpty() && it != packageName }
        val updated = (listOf(packageName) + recent).take(MAX_PACKAGES)
        val editor = prefs.edit()
            .putLong("lastAnyAt", System.currentTimeMillis())
            .putString("recent", updated.joinToString(","))
        if (monitored) {
            editor.putLong("lastMonitoredAt", System.currentTimeMillis())
                .putString("lastMonitoredPackage", packageName)
                .putInt("monitoredCount", prefs.getInt("monitoredCount", 0) + 1)
        }
        editor.apply()
    }

    @Synchronized
    fun connection(context: Context, key: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putLong(key, System.currentTimeMillis()).apply()
    }

    @Synchronized
    fun outcome(context: Context, value: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString("lastOutcome", value).apply()
    }

    @Synchronized
    fun read(context: Context): Map<String, Any> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return mapOf(
            "lastAnyAt" to prefs.getLong("lastAnyAt", 0L),
            "lastMonitoredAt" to prefs.getLong("lastMonitoredAt", 0L),
            "lastMonitoredPackage" to (prefs.getString("lastMonitoredPackage", "") ?: ""),
            "monitoredCount" to prefs.getInt("monitoredCount", 0),
            "connectedAt" to prefs.getLong("connectedAt", 0L),
            "disconnectedAt" to prefs.getLong("disconnectedAt", 0L),
            "lastOutcome" to (prefs.getString("lastOutcome", "") ?: ""),
            "recentPackages" to (prefs.getString("recent", "") ?: ""),
        )
    }
}
