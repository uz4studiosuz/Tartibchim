package uz.tartibchim.tartibchim

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import java.util.Calendar

/** Ertalabki budilnik: sozlamalar va rejalash (AlarmManager.setAlarmClock). */
object Alarm {
    private const val PREFS = "tartibchim_alarm"
    const val ACTION_RING = "uz.tartibchim.ALARM_RING"

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun on(c: Context) = prefs(c).getBoolean("on", false)
    fun reps(c: Context) = prefs(c).getInt("reps", 10)
    fun mode(c: Context) = prefs(c).getString("mode", "auto") ?: "auto"
    fun lastDismiss(c: Context) = prefs(c).getLong("last", 0L)

    fun save(c: Context, on: Boolean, wake: Int, restWake: Int, workDays: List<Int>, reps: Int, mode: String) {
        prefs(c).edit()
            .putBoolean("on", on)
            .putInt("wake", wake)
            .putInt("rest", restWake)
            .putString("days", workDays.joinToString(","))
            .putInt("reps", reps.coerceIn(1, 100))
            .putString("mode", mode)
            .apply()
        schedule(c)
    }

    fun markDismissed(c: Context) = prefs(c).edit().putLong("last", System.currentTimeMillis()).apply()

    /** Keyingi chalish vaqti (millisekund) yoki 0. */
    fun next(c: Context): Long {
        val p = prefs(c)
        if (!p.getBoolean("on", false)) return 0L
        val wake = p.getInt("wake", 360)
        val rest = p.getInt("rest", 420)
        val days = (p.getString("days", "1,2,3,4,5,6") ?: "").split(",").mapNotNull { it.trim().toIntOrNull() }.toSet()
        val now = System.currentTimeMillis()
        for (i in 0..7) {
            val cal = Calendar.getInstance()
            cal.add(Calendar.DAY_OF_YEAR, i)
            // Calendar: yakshanba=1 ... shanba=7; Dart: dushanba=1 ... yakshanba=7
            val dow = cal.get(Calendar.DAY_OF_WEEK)
            val dartDow = if (dow == Calendar.SUNDAY) 7 else dow - 1
            val m = if (days.contains(dartDow)) wake else rest
            cal.set(Calendar.HOUR_OF_DAY, m / 60)
            cal.set(Calendar.MINUTE, m % 60)
            cal.set(Calendar.SECOND, 0)
            cal.set(Calendar.MILLISECOND, 0)
            if (cal.timeInMillis > now + 5_000) return cal.timeInMillis
        }
        return 0L
    }

    private fun ringIntent(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c, 7001,
        Intent(c, AlarmReceiver::class.java).setAction(ACTION_RING),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun schedule(c: Context) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = ringIntent(c)
        am.cancel(pi)
        val t = next(c)
        if (t == 0L) return
        val show = PendingIntent.getActivity(
            c, 7002, Intent(c, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            am.setAlarmClock(AlarmManager.AlarmClockInfo(t, show), pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, t, pi)
        }
    }
}
