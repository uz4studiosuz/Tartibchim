package uz.tartibchim.tartibchim

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Budilnik vaqti keldi yoki telefon qayta yondi: chalish va keyingisini rejalash. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action == Alarm.ACTION_RING && Alarm.on(c)) {
            val s = Intent(c, AlarmService::class.java)
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(s) else c.startService(s)
        }
        Alarm.schedule(c)
    }
}
