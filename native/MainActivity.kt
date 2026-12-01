package com.studyalarm.study_pro

import android.app.Activity
import android.content.Intent
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var mp: MediaPlayer? = null
    private var rt: Ringtone? = null

    private fun stopPrev() {
        try { mp?.stop() } catch (e: Exception) {}
        try { mp?.release() } catch (e: Exception) {}
        mp = null
        try { rt?.stop() } catch (e: Exception) {}
        rt = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "studypro/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickRingtone" -> {
                        pending = result
                        val i = Intent(RingtoneManager.ACTION_RINGTONE_PICKER)
                        i.putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALL)
                        i.putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                        i.putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                        startActivityForResult(i, 77)
                    }
                    "preview" -> {
                        stopPrev()
                        val type = call.argument<String>("type") ?: "default"
                        val value = call.argument<String>("value") ?: ""
                        try {
                            if (type == "raw") {
                                val id = resources.getIdentifier(value, "raw", packageName)
                                mp = MediaPlayer.create(this, id)
                                mp?.setOnCompletionListener { stopPrev() }
                                mp?.start()
                            } else {
                                val uri = if (type == "uri") Uri.parse(value)
                                else RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                                rt = RingtoneManager.getRingtone(this, uri)
                                rt?.play()
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "stopPreview" -> {
                        stopPrev()
                        result.success(true)
                    }
                    "fullScreenSettings" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= 34) {
                                val i = Intent(
                                    "android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT",
                                    Uri.parse("package:" + packageName)
                                )
                                startActivity(i)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == 77) {
            val r = pending
            pending = null
            if (resultCode == Activity.RESULT_OK && data != null) {
                val uri: Uri? = data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                if (uri != null) {
                    var title = ""
                    try {
                        title = RingtoneManager.getRingtone(this, uri)?.getTitle(this) ?: ""
                    } catch (e: Exception) {}
                    r?.success(mapOf("uri" to uri.toString(), "title" to title))
                } else {
                    r?.success(null)
                }
            } else {
                r?.success(null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        stopPrev()
        super.onDestroy()
    }
}
