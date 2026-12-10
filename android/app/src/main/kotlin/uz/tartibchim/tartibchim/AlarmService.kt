package uz.tartibchim.tartibchim

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator

/** Budilnik ovozi va tebranishi. Mashq bajarilguncha to'xtamaydi (eng ko'pi 20 daqiqa). */
class AlarmService : Service() {
    companion object {
        const val CHANNEL = "alarm_ring"
        const val ID = 7100
        var running = false
        fun stop(c: Context) {
            running = false // darhol: qayta ochish to'xtasin
            c.stopService(Intent(c, AlarmService::class.java))
        }
    }

    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wake: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())
    private var volume = 0.15f
    private var lastOpen: Intent? = null
    private val pull = object : Runnable {
        override fun run() {
            if (!running) return
            if (!AlarmActivity.visible) {
                try { lastOpen?.let { startActivity(it) } } catch (_: Exception) {}
            }
            handler.postDelayed(this, 2000)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val test = intent?.getBooleanExtra("test", false) ?: false
        val open = Intent(this, AlarmActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
            .putExtra("test", test)
        val full = PendingIntent.getActivity(this, 7101, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = NotificationChannel(CHANNEL, "Budilnik", NotificationManager.IMPORTANCE_HIGH)
            ch.setSound(null, null)
            ch.enableVibration(false)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(ch)
        }
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL) else Notification.Builder(this)
        val n = b.setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle(if (test) "Budilnik sinovi" else "Turish vaqti!")
            .setContentText("O'chirish uchun ${Alarm.reps(this)} marta o'tirib-turing")
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setContentIntent(full)
            .setFullScreenIntent(full, true)
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(ID, n)
        }
        if (!running) {
            running = true
            ring()
        }
        // Ekran yoniq bo'lsa ham budilnik ekranini ochishga urinish.
        lastOpen = open
        try { startActivity(open) } catch (_: Exception) {}
        handler.postDelayed({ stopSelf() }, 20 * 60_000L)
        // Chiqib ketilsa yoki ilovalar tarixidan o'chirilsa — 2 soniyada qayta ochiladi.
        handler.removeCallbacks(pull)
        handler.postDelayed(pull, 2000)
        return START_NOT_STICKY
    }

    private fun ring() {
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "tartibchim:alarm").apply { acquire(21 * 60_000L) }

        // Budilnik ovozi juda past bo'lsa, kamida 80% ga ko'tariladi.
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val max = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        val want = (max * 0.8f).toInt()
        if (am.getStreamVolume(AudioManager.STREAM_ALARM) < want) {
            am.setStreamVolume(AudioManager.STREAM_ALARM, want, 0)
        }
        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                setDataSource(this@AlarmService, uri)
                isLooping = true
                setVolume(volume, volume)
                prepare()
                start()
            }
        } catch (_: Exception) {}
        // Ovoz 30 soniyada asta-sekin balandlashadi.
        val ramp = object : Runnable {
            override fun run() {
                volume = (volume + 0.06f).coerceAtMost(1f)
                try { player?.setVolume(volume, volume) } catch (_: Exception) {}
                if (volume < 1f) handler.postDelayed(this, 2000)
            }
        }
        handler.postDelayed(ramp, 2000)

        vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        val pattern = longArrayOf(0, 700, 600)
        if (Build.VERSION.SDK_INT >= 26) {
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }
    }

    override fun onDestroy() {
        running = false
        handler.removeCallbacksAndMessages(null)
        try { player?.stop(); player?.release() } catch (_: Exception) {}
        vibrator?.cancel()
        try { if (wake?.isHeld == true) wake?.release() } catch (_: Exception) {}
        super.onDestroy()
    }
}
