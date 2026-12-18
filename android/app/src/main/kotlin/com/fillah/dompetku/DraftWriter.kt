package com.fillah.dompetku

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/// Menulis draf langsung ke database app (file yang sama dengan sqflite),
/// supaya notifikasi tercatat walau app tidak dibuka. Format kolom dan kunci
/// dedupe mengikuti `DraftLocalDataSource` dan `DraftDedupe` di Dart.
object DraftWriter {
    private const val DB_NAME = "dompetku.db"
    private const val NEAR_WINDOW_MS = 2L * 60 * 1000

    enum class Result { INSERTED, DUPLICATE, UNAVAILABLE }

    /// UNAVAILABLE bila database belum ada, terkunci, atau skemanya belum siap;
    /// pemanggil lalu menyimpan teks ke antrean sebagai cadangan.
    fun write(context: Context, payment: ParsedPayment, postTime: Long): Result {
        val file = context.getDatabasePath(DB_NAME)
        if (!file.exists()) return Result.UNAVAILABLE
        var db: SQLiteDatabase? = null
        return try {
            db = SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE)
            db.rawQuery("PRAGMA busy_timeout = 5000", null).use { it.moveToFirst() }
            insert(db, payment, postTime)
        } catch (_: Exception) {
            Result.UNAVAILABLE
        } finally {
            try {
                db?.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun insert(db: SQLiteDatabase, payment: ParsedPayment, postTime: Long): Result {
        val detectedAt = iso(postTime)
        val duplicate = db.rawQuery(
            "SELECT id FROM drafts WHERE source = ? AND amount = ? AND detected_at BETWEEN ? AND ? LIMIT 1",
            arrayOf(
                payment.source,
                payment.amount.toString(),
                iso(postTime - NEAR_WINDOW_MS),
                iso(postTime + NEAR_WINDOW_MS),
            ),
        ).use { it.moveToFirst() }
        if (duplicate) return Result.DUPLICATE

        val values = ContentValues().apply {
            put("source", payment.source)
            put("kind", if (payment.isExpense) "expense" else "income")
            put("amount", payment.amount)
            put("merchant", payment.merchant)
            put("detected_at", detectedAt)
            put("status", "pending")
            put("dedupe_key", dedupeKey(payment, postTime))
            put("needs_review", 0)
        }
        val row = db.insertWithOnConflict("drafts", null, values, SQLiteDatabase.CONFLICT_IGNORE)
        return if (row == -1L) Result.DUPLICATE else Result.INSERTED
    }

    fun dedupeKey(payment: ParsedPayment, postTime: Long) =
        "notif:${payment.source}:${payment.amount}:$postTime"

    /// Sama dengan `DateTime.toUtc().toIso8601String()` di Dart (milidetik, "Z").
    fun iso(millis: Long): String {
        val format = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        format.timeZone = TimeZone.getTimeZone("UTC")
        return format.format(Date(millis))
    }
}
