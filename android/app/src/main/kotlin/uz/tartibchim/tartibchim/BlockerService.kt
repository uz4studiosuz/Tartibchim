package uz.tartibchim.tartibchim

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.inputmethod.InputMethodManager

/**
 * Tanlangan ilovalar ochilganda bosh ekranga qaytaradi va to'siq sahifasini ko'rsatadi.
 * Limitli ilovalarda ekranda ochiq turgan vaqtni sanaydi va limit tugaganda yopadi.
 * Qulf vaqtida sozlamalardagi Tartibchim sahifalarini ham yopadi.
 */
class BlockerService : AccessibilityService() {
    private var lastPkg = ""
    private var lastAt = 0L
    private var lastScan = 0L
    private var fg = ""
    private val handler = Handler(Looper.getMainLooper())

    private val guarded = setOf(
        "com.android.settings",
        "com.google.android.packageinstaller",
        "com.android.packageinstaller",
        "com.samsung.android.packageinstaller",
        "com.miui.securitycenter",
        "com.miui.packageinstaller",
        "com.coloros.safecenter",
        "com.oplus.safecenter",
        "com.transsion.phonemaster",
        "com.huawei.systemmanager",
    )

    private val tick = object : Runnable {
        override fun run() {
            try {
                val pm = getSystemService(POWER_SERVICE) as PowerManager
                val pkg = fg
                if (pkg.isNotEmpty() && pkg != packageName && pm.isInteractive) {
                    if (Blocker.limits(this@BlockerService).containsKey(pkg)) {
                        Blocker.addUsage(this@BlockerService, pkg, 5)
                    }
                    // Tun boshlansa, limit tugasa yoki 5 daqiqalik ochish tugasa — yopiladi.
                    val r = Blocker.reason(this@BlockerService, pkg)
                    if (r != null) blockFor(pkg, r, System.currentTimeMillis())
                }
            } catch (_: Exception) {
            }
            handler.postDelayed(this, 5000)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        handler.removeCallbacks(tick)
        handler.postDelayed(tick, 5000)
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        super.onDestroy()
    }

    private fun isIme(pkg: String): Boolean = try {
        val imm = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
        imm.enabledInputMethodList.any { it.packageName == pkg }
    } catch (_: Exception) {
        false
    }

    private var lastAlarmPull = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val pkg = event?.packageName?.toString() ?: return
        val now = System.currentTimeMillis()

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            pkg != "com.android.systemui" && !isIme(pkg)
        ) {
            fg = pkg
        }
        // Budilnik chalayotganda boshqa ilovaga chiqib ketib bo'lmaydi.
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && AlarmService.running &&
            !AlarmActivity.visible && pkg != "com.android.systemui" && !isIme(pkg) && now - lastAlarmPull > 1500
        ) {
            lastAlarmPull = now
            try {
                startActivity(Intent(this, AlarmActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: Exception) {}
        }
        if (pkg == packageName) return

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            val r = Blocker.reason(this, pkg)
            if (r != null) {
                blockFor(pkg, r, now)
                return
            }
        }

        if (pkg in guarded && Blocker.locked(this)) {
            if (now - lastScan < 400) return
            lastScan = now
            val root = rootInActiveWindow ?: return
            if (mentionsUs(root)) block(pkg, now, "settings")
        }
    }

    private fun mentionsUs(root: AccessibilityNodeInfo): Boolean = try {
        root.findAccessibilityNodeInfosByText("Tartibchim").isNotEmpty()
    } catch (_: Exception) {
        false
    }

    private fun blockFor(pkg: String, reason: String, now: Long) =
        block(pkg, now, if (Blocker.isSoft(this, pkg)) "soft" else reason)

    private fun block(pkg: String, now: Long, reason: String) {
        performGlobalAction(GLOBAL_ACTION_HOME)
        if (pkg != lastPkg || now - lastAt > 4000) Blocker.increment(this)
        lastPkg = pkg
        lastAt = now
        fg = ""
        try {
            startActivity(
                Intent(this, BlockActivity::class.java)
                    .putExtra("reason", reason)
                    .putExtra("pkg", pkg)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NO_ANIMATION),
            )
        } catch (_: Exception) {
        }
    }

    override fun onInterrupt() {}
}
