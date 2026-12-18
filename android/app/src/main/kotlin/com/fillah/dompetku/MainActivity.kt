package com.fillah.dompetku

import android.content.ComponentName
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import android.os.Handler
import android.os.Looper

class MainActivity : FlutterFragmentActivity() {

    /// Engine yang dilepas tidak selalu memanggil onCancel. Tanpa ini sink lama
    /// tetap terpasang dan notifikasi dikirim ke engine mati (hilang diam-diam)
    /// alih-alih masuk antrean.
    private var ownSink: ((String, String, Long) -> Unit)? = null

    private fun releaseSink() {
        // Hanya lepas sink milik activity ini, jangan milik activity baru.
        if (PaymentNotificationBridge.sink === ownSink) {
            PaymentNotificationBridge.sink = null
        }
        ownSink = null
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        releaseSink()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /// Tiap app dibuka, sambungkan ulang layanan pembaca bila ia terputus.
    override fun onStart() {
        super.onStart()
        PaymentNotificationService.requestRebindIfEnabled(this)
    }

    override fun onDestroy() {
        releaseSink()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        EventChannel(messenger, "tally/payment_notifications").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    val handler = Handler(Looper.getMainLooper())
                    // Hanya pemberitahuan; teks ada di antrean native.
                    val sink: (String, String, Long) -> Unit = { _, _, _ ->
                        handler.post { events.success(true) }
                    }
                    ownSink = sink
                    PaymentNotificationBridge.sink = sink
                }

                override fun onCancel(arguments: Any?) {
                    releaseSink()
                }
            },
        )

        MethodChannel(messenger, "tally/notification_access").setMethodCallHandler { call, result ->
            when (call.method) {
                "isEnabled" -> {
                    val enabled = PaymentNotificationService.isAccessEnabled(this)
                    if (enabled) PaymentNotificationService.requestRebindIfEnabled(this)
                    result.success(enabled)
                }
                "openBatterySettings" -> {
                    startActivity(android.content.Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    result.success(null)
                }
                "drainPending" -> result.success(PendingNotificationStore.drain(this))
                "diagnostics" -> result.success(NotificationDiagnostics.read(this))
                "openSettings" -> {
                    startActivity(android.content.Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                "openAppDetails" -> {
                    val intent = android.content.Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        android.net.Uri.parse("package:$packageName"),
                    )
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
