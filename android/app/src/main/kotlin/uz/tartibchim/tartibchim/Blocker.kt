package uz.tartibchim.tartibchim

import android.content.Context
import android.content.SharedPreferences
import android.provider.Settings
import android.text.TextUtils
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/** Bloklash sozlamalari. Qulf vaqtida ularni yumshatib bo'lmaydi. */
object Blocker {
    private const val PREFS = "tartibchim_blocker"
    const val SOFT_MAX = 3
    const val SOFT_MINUTES = 5

    data class Config(
        val apps: Set<String>,
        val enabled: Boolean,
        val until: Long,
        val limits: Map<String, Int>,
        val schedOn: Boolean,
        val schedFrom: Int,
        val schedTo: Int,
        val schedApps: Set<String>,
        val softApps: Set<String>,
    )

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun set(c: Context, k: String): Set<String> = prefs(c).getStringSet(k, emptySet()) ?: emptySet()

    fun apps(c: Context): Set<String> = set(c, "apps")
    fun enabled(c: Context): Boolean = prefs(c).getBoolean("enabled", false)
    fun until(c: Context): Long = prefs(c).getLong("until", 0L)
    fun locked(c: Context): Boolean = until(c) > System.currentTimeMillis()
    fun schedOn(c: Context): Boolean = prefs(c).getBoolean("sched_on", false)
    fun schedFrom(c: Context): Int = prefs(c).getInt("sched_from", 22 * 60 + 30)
    fun schedTo(c: Context): Int = prefs(c).getInt("sched_to", 6 * 60)
    fun schedApps(c: Context): Set<String> = set(c, "sched_apps")
    fun softApps(c: Context): Set<String> = set(c, "soft_apps")

    fun config(c: Context) = Config(
        apps(c), enabled(c), until(c), limits(c), schedOn(c), schedFrom(c), schedTo(c), schedApps(c), softApps(c),
    )

    /** Limitlar: paket -> daqiqa. */
    fun limits(c: Context): Map<String, Int> {
        val out = HashMap<String, Int>()
        for (e in set(c, "limits")) {
            val i = e.lastIndexOf('|')
            if (i <= 0) continue
            val m = e.substring(i + 1).toIntOrNull() ?: continue
            out[e.substring(0, i)] = m
        }
        return out
    }

    private fun fmt(d: Date): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(d)
    private fun day(): String = fmt(Date())

    private fun nowMinutes(): Int {
        val cal = Calendar.getInstance()
        return cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
    }

    fun inNight(c: Context): Boolean {
        if (!schedOn(c)) return false
        val f = schedFrom(c)
        val t = schedTo(c)
        val m = nowMinutes()
        return if (f <= t) m in f until t else (m >= f || m < t)
    }

    /** Tungi oyna boshlangan kun (yarim tundan keyin ham kechagi tun hisoblanadi). */
    private fun nightKey(c: Context): String {
        val f = schedFrom(c)
        val t = schedTo(c)
        val cal = Calendar.getInstance()
        if (f > t && nowMinutes() < t) cal.add(Calendar.DAY_OF_YEAR, -1)
        return "soft_n_" + fmt(cal.time)
    }

    fun usedSeconds(c: Context, pkg: String): Int = prefs(c).getInt("use_${day()}_$pkg", 0)

    fun addUsage(c: Context, pkg: String, sec: Int) {
        val k = "use_${day()}_$pkg"
        val p = prefs(c)
        p.edit().putInt(k, p.getInt(k, 0) + sec).apply()
    }

    fun limitReached(c: Context, pkg: String): Boolean {
        val m = limits(c)[pkg] ?: return false
        return usedSeconds(c, pkg) >= m * 60
    }

    fun softOpen(c: Context, pkg: String): Boolean = prefs(c).getLong("soft_until_$pkg", 0L) > System.currentTimeMillis()

    fun softLeft(c: Context): Int = (SOFT_MAX - prefs(c).getInt(nightKey(c), 0)).coerceAtLeast(0)

    /** Yumshoq ochish: 5 daqiqa, bir kechada 3 marta. */
    fun softUnlock(c: Context, pkg: String): Boolean {
        if (softLeft(c) <= 0) return false
        val k = nightKey(c)
        val p = prefs(c)
        p.edit()
            .putInt(k, p.getInt(k, 0) + 1)
            .putLong("soft_until_$pkg", System.currentTimeMillis() + SOFT_MINUTES * 60_000L)
            .apply()
        return true
    }

    /** Ilova hozir yopilishi kerakmi. null: ruxsat, aks holda sabab: app, night, limit. */
    fun reason(c: Context, pkg: String): String? {
        val r = when {
            (enabled(c) || locked(c)) && apps(c).contains(pkg) -> "app"
            inNight(c) && schedApps(c).contains(pkg) -> "night"
            limitReached(c, pkg) -> "limit"
            else -> null
        } ?: return null
        if (softApps(c).contains(pkg) && softOpen(c, pkg)) return null
        return r
    }

    fun isSoft(c: Context, pkg: String): Boolean = softApps(c).contains(pkg)

    /** null: saqlandi, aks holda xato matni. */
    fun save(c: Context, n: Config): String? {
        if (locked(c)) {
            val o = config(c)
            if (!n.apps.containsAll(o.apps)) return "Qulf vaqtida ilovani ro'yxatdan olib bo'lmaydi"
            if (!n.enabled && o.enabled) return "Qulf vaqtida bloklashni o'chirib bo'lmaydi"
            if (n.until < o.until) return "Qulf muddatini qisqartirib bo'lmaydi"
            for ((pkg, m) in o.limits) {
                val v = n.limits[pkg]
                if (v == null || v > m) return "Qulf vaqtida limitni oshirib yoki olib bo'lmaydi"
            }
            if (o.schedOn && !n.schedOn) return "Qulf vaqtida tungi bloklashni o'chirib bo'lmaydi"
            if (o.schedOn && (n.schedFrom != o.schedFrom || n.schedTo != o.schedTo)) return "Qulf vaqtida tungi vaqtni o'zgartirib bo'lmaydi"
            if (!n.schedApps.containsAll(o.schedApps)) return "Qulf vaqtida tungi ro'yxatdan ilova olib bo'lmaydi"
            if (!o.softApps.containsAll(n.softApps)) return "Qulf vaqtida yumshoq ochishni qo'shib bo'lmaydi"
        }
        prefs(c).edit()
            .putStringSet("apps", HashSet(n.apps))
            .putBoolean("enabled", n.enabled)
            .putLong("until", n.until)
            .putStringSet("limits", n.limits.map { "${it.key}|${it.value}" }.toHashSet())
            .putBoolean("sched_on", n.schedOn)
            .putInt("sched_from", n.schedFrom)
            .putInt("sched_to", n.schedTo)
            .putStringSet("sched_apps", HashSet(n.schedApps))
            .putStringSet("soft_apps", HashSet(n.softApps))
            .apply()
        return null
    }

    private fun todayKey(): String = "count_" + day()

    fun countToday(c: Context): Int = prefs(c).getInt(todayKey(), 0)

    fun increment(c: Context) {
        val p = prefs(c)
        val k = todayKey()
        p.edit().putInt(k, p.getInt(k, 0) + 1).putInt("total", p.getInt("total", 0) + 1).apply()
    }

    fun total(c: Context): Int = prefs(c).getInt("total", 0)

    fun serviceOn(c: Context): Boolean {
        val on = Settings.Secure.getInt(c.contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED, 0) == 1
        if (!on) return false
        val list = Settings.Secure.getString(c.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(list)
        val me = c.packageName + "/" + BlockerService::class.java.name
        val meShort = c.packageName + "/.BlockerService"
        for (s in splitter) {
            if (s.equals(me, true) || s.equals(meShort, true)) return true
        }
        return false
    }
}
