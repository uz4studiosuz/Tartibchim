package uz.tartibchim.tartibchim

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.Button
import android.widget.TextView

/** "To'xtang" sahifasi. Yumshoq rejimda 15 soniya kutib, 5 daqiqaga ochish mumkin. */
class BlockActivity : Activity() {
    private val lines = listOf(
        "Albatta, Alloh sabr qiluvchilar bilan birgadir. (Baqara, 153)",
        "Kuchli odam kurashda yenguvchi emas, g'azab paytida o'zini tutuvchidir. (Hadis)",
        "Vaqt — umr. Uni nimaga sarflayotganingizga qarang.",
        "Bu ilovani o'zingiz yopgansiz. O'sha qaroringizga sodiq qoling.",
        "Telefonni qo'ying, 2 rakat namoz o'qing yoki 10 marta istig'for ayting.",
        "Hozir turing, bir stakan suv iching va bir ishni bajaring.",
    )
    private val handler = Handler(Looper.getMainLooper())
    private var wait = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_block)
        findViewById<Button>(R.id.b_home).setOnClickListener { goHome() }
        findViewById<Button>(R.id.b_app).setOnClickListener {
            startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            finish()
        }
        render()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        render()
    }

    private fun hm(m: Int) = String.format("%02d:%02d", m / 60, m % 60)

    private fun render() {
        handler.removeCallbacksAndMessages(null)
        val reason = intent.getStringExtra("reason")
        val pkg = intent.getStringExtra("pkg") ?: ""
        val title = findViewById<TextView>(R.id.b_title)
        val text = findViewById<TextView>(R.id.b_text)
        val open = findViewById<Button>(R.id.b_open)
        title.text = when (reason) {
            "settings" -> "Himoya yoqilgan"
            "limit" -> "Bugungi limit tugadi"
            "night" -> "Uxlash vaqti"
            "soft" -> "Rostdan kerakmi?"
            else -> "Bu ilova yopilgan"
        }
        text.text = when (reason) {
            "settings" -> "Qulf muddati tugaguncha Tartibchim himoyasini o'chirib yoki ilovani o'chirib bo'lmaydi."
            "limit" -> "Bu ilova uchun belgilagan kunlik vaqtingiz tugadi. Ertaga yana ochiladi."
            "night" -> "Tungi bloklash: ${hm(Blocker.schedFrom(this))} – ${hm(Blocker.schedTo(this))}. Telefonni boshqa xonaga qo'ying, yotish duosini o'qing."
            "soft" -> "Bu ilova hozir yopiq. Ish uchun kerak bo'lsa, 15 soniyadan keyin ${Blocker.SOFT_MINUTES} daqiqaga ochishingiz mumkin. Bu kecha qoldi: ${Blocker.softLeft(this)} marta."
            else -> lines[(System.currentTimeMillis() / 1000 % lines.size).toInt()]
        }
        findViewById<TextView>(R.id.b_count).text = "Bugun ${Blocker.countToday(this)} marta to'xtadingiz"

        if (reason == "soft" && pkg.isNotEmpty() && Blocker.softLeft(this) > 0) {
            open.visibility = View.VISIBLE
            open.isEnabled = false
            wait = 15
            val tick = object : Runnable {
                override fun run() {
                    if (wait > 0) {
                        open.text = "Kuting: $wait"
                        wait--
                        handler.postDelayed(this, 1000)
                    } else {
                        open.isEnabled = true
                        open.text = "${Blocker.SOFT_MINUTES} daqiqaga ochish"
                    }
                }
            }
            tick.run()
            open.setOnClickListener {
                if (Blocker.softUnlock(this, pkg)) {
                    val launch = packageManager.getLaunchIntentForPackage(pkg)
                    if (launch != null) startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }
                finish()
            }
        } else {
            open.visibility = View.GONE
        }
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    private fun goHome() {
        startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        finish()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() = goHome()
}
