package com.example.mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.MediaPlayer
import android.media.AudioAttributes
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings

class MainActivity : FlutterActivity() {
    private var reportExport: ReportExport? = null
    private var alphabetPlayer: MediaPlayer? = null
    private var alphabetPrepared = false
    private var alphabetVolume = 1f
    private var alphabetSpeed = 1f
    private fun applyAlphabetSettings() {
        if (!alphabetPrepared) return
        alphabetPlayer?.let { player ->
            player.setVolume(alphabetVolume, alphabetVolume)
            if (android.os.Build.VERSION.SDK_INT >= 23) {
                player.playbackParams = android.media.PlaybackParams().setPitch(1f).setSpeed(alphabetSpeed)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        reportExport = ReportExport(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bacatepat/device_permissions")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "microphoneStatus" -> {
                        val granted = android.os.Build.VERSION.SDK_INT < 23 ||
                            checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
                        val asked = getPreferences(MODE_PRIVATE).getBoolean("microphone_requested", false)
                        result.success(when {
                            granted -> "granted"
                            !asked -> "not_requested"
                            shouldShowRequestPermissionRationale(Manifest.permission.RECORD_AUDIO) -> "denied"
                            else -> "blocked"
                        })
                    }
                    "markMicrophoneRequested" -> {
                        getPreferences(MODE_PRIVATE).edit().putBoolean("microphone_requested", true).apply()
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "bacatepat/alphabet_audio")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "stop" -> { stopAlphabet(); result.success(null) }
                "settings" -> {
                    alphabetVolume = (call.argument<Number>("volume")?.toFloat() ?: 1f).coerceIn(0f, 1f)
                    alphabetSpeed = (call.argument<Number>("speed")?.toFloat() ?: 1f).coerceIn(.5f, 1.5f)
                    try { applyAlphabetSettings(); result.success(null) }
                    catch (error: Exception) { result.error("settings_failed", error.message, null) }
                }
                "play" -> {
                    stopAlphabet()
                    alphabetVolume = (call.argument<Number>("volume")?.toFloat() ?: 1f).coerceIn(0f, 1f)
                    alphabetSpeed = (call.argument<Number>("speed")?.toFloat() ?: 1f).coerceIn(.5f, 1.5f)
                    val asset = call.argument<String>("asset")
                    val request = call.argument<Int>("request")
                    if (asset == null || request == null || !asset.matches(Regex("assets/audio/alphabet/((letters|words)/[a-z]|(teacher/)?[a-z](-word)?)\\.mp3"))) {
                        result.error("invalid_asset", "Expected a bundled alphabet recording", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val player = MediaPlayer()
                        alphabetPlayer = player
                        player.setAudioAttributes(AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                        val assetKey = io.flutter.FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
                        assets.openFd(assetKey).use {
                            player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
                        }
                        player.setOnPreparedListener {
                            if (alphabetPlayer === player) {
                                alphabetPrepared = true
                                applyAlphabetSettings()
                                player.start()
                                channel.invokeMethod("started", request)
                            }
                        }
                        player.setOnCompletionListener {
                            if (alphabetPlayer === player) {
                                stopAlphabet()
                                channel.invokeMethod("completed", request)
                            }
                        }
                        player.setOnErrorListener { _, what, extra ->
                            if (alphabetPlayer === player) {
                                stopAlphabet()
                                channel.invokeMethod("failed", mapOf("request" to request, "code" to "android-media-$what-$extra"))
                            }
                            true
                        }
                        player.prepareAsync()
                        result.success(null)
                    } catch (error: Exception) {
                        stopAlphabet()
                        result.error("playback_failed", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun stopAlphabet() {
        alphabetPrepared = false
        alphabetPlayer?.release()
        alphabetPlayer = null
    }

    override fun onStop() { stopAlphabet(); super.onStop() }
    override fun onDestroy() { stopAlphabet(); super.onDestroy() }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (reportExport?.finish(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

}
