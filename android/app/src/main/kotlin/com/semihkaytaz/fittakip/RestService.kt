package com.semihkaytaz.fittakip

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Setler arası dinlenme sayacı (lib/dinlenme.dart başlatır). Android arka plandaki uygulamayı
 * dondurduğu için süre bitimini bu kısa ön plan hizmeti (shortService, en çok ~3 dk) haber verir.
 */
class RestService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var lock: PowerManager.WakeLock? = null
    private var end = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        end = intent?.getLongExtra(EXTRA_END, 0L) ?: 0L
        val left = end - System.currentTimeMillis()
        val type = if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE else 0
        try {
            ServiceCompat.startForeground(this, COUNT_ID, countdown(this, end), type)
        } catch (e: Exception) {
            stopSelf() // ön plana geçilemedi: yedek alarm haber verecek
            return START_NOT_STICKY
        }
        handler.removeCallbacksAndMessages(null)
        if (left <= 0) {
            stopSelf()
            return START_NOT_STICKY
        }
        hold(left + 5000)
        handler.postDelayed({ finish() }, left)
        return START_NOT_STICKY
    }

    private fun finish() {
        alert(this, end)
        stopSelf()
    }

    /** ~3 dk sınırı doldu. Bitmesine az kaldıysa haber ver; yoksa sayaç bildirimi kalsın, yedek alarm çalar. */
    override fun onTimeout(startId: Int) {
        val left = end - System.currentTimeMillis()
        if (left < 4000) {
            finish()
            return
        }
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        manager(this).notify(COUNT_ID, countdown(this, end))
        stopSelf()
    }

    override fun onTimeout(startId: Int, fgsType: Int) = onTimeout(startId)

    private fun hold(ms: Long) {
        release()
        lock = (getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "FitRota:dinlenme").apply {
                setReferenceCounted(false)
                acquire(minOf(ms, 4 * 60 * 1000L))
            }
    }

    private fun release() {
        lock?.let { if (it.isHeld) it.release() }
        lock = null
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        release()
        super.onDestroy()
    }

    companion object {
        private const val EXTRA_END = "end"
        private const val COUNT_ID = 4
        private const val DONE_ID = 5
        private const val DONE_CHANNEL = "dinlenme"
        private const val COUNT_CHANNEL = "dinlenme_sayac"

        /** Uygulama ekrandaysa bildirim yerine uygulama içi uyarı gösterilir. */
        var appVisible = false

        private fun manager(c: Context) = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        fun start(c: Context, end: Long) {
            val i = Intent(c, RestService::class.java).putExtra(EXTRA_END, end)
            try {
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) {
                // Android izin vermedi: yedek alarm haber verecek
            }
        }

        /** Sayaç iptal edildi ya da uygulama içinde bitti. */
        fun stop(c: Context) {
            c.stopService(Intent(c, RestService::class.java))
            manager(c).cancel(COUNT_ID)
        }

        /** Süre arka planda doldu; hizmet haber vermediyse (ör. 3 dk sınırı) burada verilir. */
        fun expired(c: Context, end: Long) {
            alert(c, end)
            stop(c)
        }

        fun clearAlert(c: Context) = manager(c).cancel(DONE_ID)

        private fun channels(c: Context) {
            if (Build.VERSION.SDK_INT < 26) return
            manager(c).createNotificationChannels(
                listOf(
                    NotificationChannel(DONE_CHANNEL, "Dinlenme bitti", NotificationManager.IMPORTANCE_HIGH).apply {
                        description = "Setler arası dinlenme süresi dolunca haber verir"
                        enableVibration(true)
                    },
                    NotificationChannel(COUNT_CHANNEL, "Dinlenme sayacı", NotificationManager.IMPORTANCE_LOW).apply {
                        description = "Dinlenirken kalan süre"
                    },
                ),
            )
        }

        private fun open(c: Context): PendingIntent = PendingIntent.getActivity(
            c, 41,
            Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        private fun countdown(c: Context, end: Long): Notification {
            channels(c)
            return NotificationCompat.Builder(c, COUNT_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_fitrota)
                .setContentTitle("Dinlenme sürüyor")
                .setContentText("Süre dolunca haber vereceğim.")
                .setContentIntent(open(c))
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .setShowWhen(true)
                .setWhen(end)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .setTimeoutAfter(maxOf(1L, end - System.currentTimeMillis() + 1000))
                .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                .build()
        }

        private var alerted = 0L

        private fun alert(c: Context, end: Long) {
            if (appVisible || alerted == end) return
            alerted = end
            channels(c)
            val n = NotificationCompat.Builder(c, DONE_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_fitrota)
                .setContentTitle("Dinlenme bitti 💪")
                .setContentText("Sıradaki set seni bekliyor.")
                .setContentIntent(open(c))
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setTimeoutAfter(120000)
                .build()
            manager(c).notify(DONE_ID, n)
        }
    }
}
