package com.semihkaytaz.fittakip

import android.view.WindowManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Dinlenme sayacı (lib/dinlenme.dart)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fitrota/dinlenme").setMethodCallHandler { call, result ->
            when (call.method) {
                "basla" -> RestService.start(this, (call.arguments as Number).toLong())
                "dur" -> RestService.stop(this)
                // Antrenman modunda ekran kapanmasın
                "ekran" -> if (call.arguments == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                "bitti" -> RestService.expired(this, (call.arguments as Number).toLong())
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
        // Yeni sürüm denetimi (lib/guncelleme.dart): sürüm kodu, güncelse 0, denetlenemezse -1
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fitrota/guncelleme").setMethodCallHandler { call, result ->
            if (call.method != "denetle") return@setMethodCallHandler result.notImplemented()
            AppUpdateManagerFactory.create(applicationContext).appUpdateInfo
                .addOnSuccessListener { info ->
                    val a = info.updateAvailability()
                    val waiting = a == UpdateAvailability.UPDATE_AVAILABLE || a == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS
                    result.success(if (waiting) info.availableVersionCode() else 0)
                }
                .addOnFailureListener { result.success(-1) }
        }
    }

    override fun onStart() {
        super.onStart()
        RestService.appVisible = true
        RestService.clearAlert(this)
    }

    override fun onStop() {
        RestService.appVisible = false
        super.onStop()
    }
}
