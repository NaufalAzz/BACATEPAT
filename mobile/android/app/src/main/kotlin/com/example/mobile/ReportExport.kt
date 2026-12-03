package com.example.mobile

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class ReportExport(private val activity: Activity, messenger: BinaryMessenger) {
    private var pending: MethodChannel.Result? = null
    private var bytes: ByteArray? = null
    init {
        MethodChannel(messenger, "bacatepat/report_export").setMethodCallHandler { call, result ->
            val data = call.argument<ByteArray>("bytes")
            if (call.method != "save") result.notImplemented()
            else if (pending != null) result.error("busy", "Selesaikan penyimpanan sebelumnya.", null)
            else if (data == null || data.size > 10000000) result.error("invalid_file", "Berkas laporan tidak valid.", null)
            else {
                pending = result; bytes = data
                try {
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE); type = "application/pdf"
                        putExtra(Intent.EXTRA_TITLE, call.argument<String>("name") ?: "laporan.pdf")
                    }
                    activity.startActivityForResult(intent, 8042)
                } catch (error: Exception) { clear(); result.error("export_failed", error.message, null) }
            }
        }
    }
    fun finish(request: Int, result: Int, intent: Intent?): Boolean {
        if (request != 8042) return false
        val callback = pending ?: return true
        try {
            val uri = intent?.data
            if (result != Activity.RESULT_OK || uri == null) callback.error("cancelled", "Penyimpanan dibatalkan.", null)
            else {
                val stream = activity.contentResolver.openOutputStream(uri) ?: throw IllegalStateException("Berkas tidak dapat dibuka.")
                stream.use { it.write(bytes ?: throw IllegalStateException("Berkas tidak tersedia.")) }
                callback.success(null)
            }
        } catch(error: Exception) { callback.error("export_failed", error.message, null) }
        finally { clear() }
        return true
    }
    fun clear() { bytes = null; pending = null }
}
