package uz.tartibchim.tartibchim

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.annotation.OptIn
import androidx.camera.core.CameraSelector
import androidx.camera.core.ExperimentalGetImage
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.pose.Pose
import com.google.mlkit.vision.pose.PoseDetection
import com.google.mlkit.vision.pose.PoseDetector
import com.google.mlkit.vision.pose.PoseLandmark
import com.google.mlkit.vision.pose.defaults.PoseDetectorOptions
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.acos
import kotlin.math.max
import kotlin.math.sqrt

/**
 * Budilnik ekrani: o'chirish uchun N marta o'tirib-turish kerak.
 * Asosiy usul — kamera (tana skeleti, tizza burchagi). Sensor — faqat qo'lda tanlansa.
 */
class AlarmActivity : ComponentActivity(), SensorEventListener {
    companion object {
        @Volatile var visible = false
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var sm: SensorManager
    private lateinit var countText: TextView
    private lateinit var phaseText: TextView
    private lateinit var angleText: TextView
    private lateinit var hintText: TextView
    private lateinit var modeBtn: Button
    private lateinit var bar: View
    private lateinit var barBg: FrameLayout
    private lateinit var preview: PreviewView
    private lateinit var overlay: SkeletonView
    private var target = 10
    private var count = 0
    private var test = false
    private var done = false
    private var camera = false

    // Kamera
    private var executor: ExecutorService? = null
    private var detector: PoseDetector? = null
    private var provider: ProcessCameraProvider? = null
    private var down = false
    private var downFrames = 0
    private var upFrames = 0
    private var lastPoseRep = 0L

    // Sensor
    private val gravity = FloatArray(3)
    private var gravityReady = 0
    private var smooth = 0f
    private var state = 0
    private var stateAt = 0L
    private var lastRep = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        test = intent.getBooleanExtra("test", false)
        target = Alarm.reps(this)
        sm = getSystemService(SENSOR_SERVICE) as SensorManager
        buildUi()
        if (Alarm.mode(this) == "sensor") startSensor(null) else startCamera()
    }

    override fun onResume() {
        super.onResume()
        visible = true
    }

    override fun onPause() {
        visible = false
        super.onPause()
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun text(size: Float, color: Int, bold: Boolean = false) = TextView(this).apply {
        textSize = size
        setTextColor(color)
        gravity = Gravity.CENTER
        if (bold) typeface = Typeface.DEFAULT_BOLD
    }

    private fun round(color: Int, r: Int) = GradientDrawable().apply { setColor(color); cornerRadius = dp(r).toFloat() }

    private fun buildUi() {
        val green = Color.parseColor("#5BC08A")
        val root = FrameLayout(this)
        root.setBackgroundColor(Color.parseColor("#0E0F10"))
        preview = PreviewView(this).apply {
            visibility = View.GONE
            scaleType = PreviewView.ScaleType.FILL_CENTER
        }
        root.addView(preview, FrameLayout.LayoutParams(-1, -1))
        overlay = SkeletonView(this)
        root.addView(overlay, FrameLayout.LayoutParams(-1, -1))

        // Yuqori: soat va sarlavha
        val top = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(20), dp(44), dp(20), dp(12))
        }
        top.addView(text(40f, Color.WHITE, true).apply { text = SimpleDateFormat("HH:mm", Locale.US).format(Date()); setShadowLayer(8f, 0f, 0f, Color.BLACK) })
        top.addView(text(17f, Color.WHITE, true).apply {
            text = if (test) "Budilnik sinovi" else "Turing! Yangi kun boshlandi"
            setShadowLayer(8f, 0f, 0f, Color.BLACK)
        })
        hintText = text(14f, Color.WHITE).apply {
            setPadding(dp(14), dp(8), dp(14), dp(8))
            background = round(Color.parseColor("#99000000"), 12)
        }
        top.addView(hintText, LinearLayout.LayoutParams(-2, -2).apply { topMargin = dp(10) })
        root.addView(top, FrameLayout.LayoutParams(-1, -2, Gravity.TOP))

        // Pastki karta: hisob, burchak, holat, jarayon
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(16), dp(20), dp(16))
            background = round(Color.parseColor("#E61B1C1E"), 24)
        }
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        val left = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        left.addView(text(13f, Color.parseColor("#A0A4A8")).apply { text = "O'tirib-turish"; gravity = Gravity.START })
        countText = text(44f, Color.WHITE, true).apply { text = "0 / $target"; gravity = Gravity.START }
        left.addView(countText)
        row.addView(left, LinearLayout.LayoutParams(0, -2, 1f))
        val right = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.END }
        angleText = text(13f, Color.parseColor("#A0A4A8")).apply { text = "Tizza: —"; gravity = Gravity.END }
        right.addView(angleText)
        phaseText = text(18f, green, true).apply { text = "Tayyorlaning"; gravity = Gravity.END }
        right.addView(phaseText)
        row.addView(right, LinearLayout.LayoutParams(-2, -2))
        card.addView(row)

        barBg = FrameLayout(this).apply { background = round(Color.parseColor("#33FFFFFF"), 4) }
        bar = View(this).apply { background = round(green, 4) }
        barBg.addView(bar, FrameLayout.LayoutParams(0, -1))
        card.addView(barBg, LinearLayout.LayoutParams(-1, dp(8)).apply { topMargin = dp(12); bottomMargin = dp(14) })

        modeBtn = button("", "#2C2E31").apply { setOnClickListener { if (camera) startSensor(null) else startCamera() } }
        card.addView(modeBtn, LinearLayout.LayoutParams(-1, dp(48)))
        if (test) {
            val stop = button("Sinovni to'xtatish", "#2C2E31").apply { setOnClickListener { finishAlarm(false) } }
            card.addView(stop, LinearLayout.LayoutParams(-1, dp(48)).apply { topMargin = dp(8) })
        }
        root.addView(card, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM).apply {
            setMargins(dp(14), 0, dp(14), dp(28))
        })
        setContentView(root)
    }

    private fun button(label: String, bg: String) = Button(this).apply {
        text = label
        isAllCaps = false
        textSize = 15f
        setTextColor(Color.WHITE)
        background = round(Color.parseColor(bg), 14)
    }

    private fun hasCamera() =
        packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY) &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    private fun progress() {
        countText.text = "$count / $target"
        barBg.post {
            val lp = bar.layoutParams
            lp.width = (barBg.width * count.coerceAtMost(target) / target.toFloat()).toInt()
            bar.layoutParams = lp
        }
    }

    // ---------------- Sensor (faqat qo'lda tanlansa) ----------------

    private fun startSensor(reason: String?) {
        stopCamera()
        camera = false
        preview.visibility = View.GONE
        overlay.clear()
        state = 0
        gravityReady = 0
        smooth = 0f
        sm.registerListener(this, sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER), SensorManager.SENSOR_DELAY_GAME)
        hintText.text = (if (reason != null) "$reason. " else "") +
            "Telefonni ko'kragingizda ikki qo'llab mahkam ushlang va sekin, to'liq o'tirib-turing."
        angleText.text = "Sensor rejimi"
        phaseText.text = "O'tiring"
        modeBtn.text = "Kamera bilan sanash"
        modeBtn.visibility = if (hasCamera()) View.VISIBLE else View.GONE
    }

    override fun onSensorChanged(e: SensorEvent) {
        if (camera || done) return
        val a = 0.92f
        for (i in 0..2) gravity[i] = if (gravityReady < 10) e.values[i] else a * gravity[i] + (1 - a) * e.values[i]
        gravityReady++
        if (gravityReady < 25) return
        val gNorm = sqrt(gravity[0] * gravity[0] + gravity[1] * gravity[1] + gravity[2] * gravity[2])
        if (gNorm < 1f) return
        var v = 0f
        for (i in 0..2) v += (e.values[i] - gravity[i]) * gravity[i] / gNorm
        smooth = 0.8f * smooth + 0.2f * v
        val t = SystemClock.elapsedRealtime()
        val th = 2.2f
        // Pastga tezlanish -> pastda to'xtash -> tepada to'xtash. Kichik qimirlash sanalmaydi.
        when (state) {
            0 -> if (smooth < -th) { state = 1; stateAt = t; phaseText.text = "Pastga..." }
            1 -> when {
                smooth > th && t - stateAt > 200 -> { state = 2; stateAt = t; phaseText.text = "Endi turing" }
                t - stateAt > 3000 -> { state = 0; phaseText.text = "O'tiring" }
            }
            2 -> when {
                smooth < -th * 0.8f && t - stateAt > 350 -> {
                    if (t - lastRep > 1500) { lastRep = t; rep() }
                    state = 0
                    phaseText.text = "O'tiring"
                }
                t - stateAt > 4000 -> { state = 0; phaseText.text = "O'tiring" }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    // ---------------- Kamera (asosiy) ----------------

    private fun startCamera() {
        if (!hasCamera()) {
            startSensor("Kamera ruxsati yo'q (Tartibchim → Kun tartibi → Budilnik)")
            return
        }
        sm.unregisterListener(this)
        camera = true
        down = false
        downFrames = 0
        upFrames = 0
        preview.visibility = View.VISIBLE
        hintText.text = "Telefonni 2–3 metr narida tik qo'ying: boshdan oyoqqacha ko'rinib turing."
        angleText.text = "Tizza: —"
        phaseText.text = "Tayyorlaning"
        modeBtn.text = "Sensor bilan sanash (qo'lda ushlab)"
        modeBtn.visibility = View.VISIBLE
        try {
            if (detector == null) {
                detector = PoseDetection.getClient(
                    PoseDetectorOptions.Builder().setDetectorMode(PoseDetectorOptions.STREAM_MODE).build(),
                )
            }
        } catch (e: Throwable) {
            startSensor("Kamera modeli ochilmadi")
            return
        }
        if (executor == null) executor = Executors.newSingleThreadExecutor()
        val f = ProcessCameraProvider.getInstance(this)
        f.addListener({
            try {
                val p = f.get()
                provider = p
                val pv = Preview.Builder().build().also { it.setSurfaceProvider(preview.surfaceProvider) }
                val analysis = ImageAnalysis.Builder()
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .build()
                analysis.setAnalyzer(executor!!) { proxy -> analyze(proxy) }
                p.unbindAll()
                val front = p.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)
                overlay.mirror = front
                p.bindToLifecycle(this, if (front) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA, pv, analysis)
            } catch (_: Throwable) {
                startSensor("Kamera ochilmadi")
            }
        }, ContextCompat.getMainExecutor(this))
    }

    @OptIn(ExperimentalGetImage::class)
    private fun analyze(proxy: ImageProxy) {
        val media = proxy.image
        val det = detector
        if (media == null || det == null || !camera) { proxy.close(); return }
        val rot = proxy.imageInfo.rotationDegrees
        val w = if (rot == 90 || rot == 270) proxy.height else proxy.width
        val h = if (rot == 90 || rot == 270) proxy.width else proxy.height
        try {
            det.process(InputImage.fromMediaImage(media, rot))
                .addOnSuccessListener { pose -> onPose(pose, w, h) }
                .addOnCompleteListener { proxy.close() }
        } catch (_: Throwable) {
            proxy.close()
        }
    }

    private fun angle(a: PoseLandmark, b: PoseLandmark, c: PoseLandmark): Double {
        val x1 = (a.position.x - b.position.x).toDouble()
        val y1 = (a.position.y - b.position.y).toDouble()
        val x2 = (c.position.x - b.position.x).toDouble()
        val y2 = (c.position.y - b.position.y).toDouble()
        val d = sqrt(x1 * x1 + y1 * y1) * sqrt(x2 * x2 + y2 * y2)
        if (d < 1e-6) return 180.0
        return Math.toDegrees(acos(((x1 * x2 + y1 * y2) / d).coerceIn(-1.0, 1.0)))
    }

    private fun onPose(pose: Pose, w: Int, h: Int) {
        if (!camera || done) return
        overlay.show(pose, w, h)
        fun leg(hp: Int, k: Int, a: Int): Pair<Double, Float>? {
            val hip = pose.getPoseLandmark(hp) ?: return null
            val knee = pose.getPoseLandmark(k) ?: return null
            val ankle = pose.getPoseLandmark(a) ?: return null
            val conf = minOf(hip.inFrameLikelihood, knee.inFrameLikelihood, ankle.inFrameLikelihood)
            return angle(hip, knee, ankle) to conf
        }
        val legs = listOfNotNull(
            leg(PoseLandmark.LEFT_HIP, PoseLandmark.LEFT_KNEE, PoseLandmark.LEFT_ANKLE),
            leg(PoseLandmark.RIGHT_HIP, PoseLandmark.RIGHT_KNEE, PoseLandmark.RIGHT_ANKLE),
        ).filter { it.second >= 0.6f }
        if (legs.isEmpty()) {
            angleText.text = "Tizza: —"
            hintText.text = "Oyoqlaringiz ko'rinmayapti: telefonni uzoqroq qo'ying yoki chiroqni yoqing."
            downFrames = 0
            upFrames = 0
            return
        }
        hintText.text = "Tizzangiz 90° gacha bukilsin, keyin to'liq turing."
        val ang = legs.map { it.first }.average()
        angleText.text = "Tizza: ${ang.toInt()}°"
        // Holat 3 kadr ketma-ket tasdiqlanganda o'zgaradi: tasodifiy kadr sanalmaydi.
        if (!down) {
            downFrames = if (ang < 100) downFrames + 1 else 0
            if (downFrames >= 3) { down = true; upFrames = 0; phaseText.text = "Endi turing" }
            else phaseText.text = "Pastga tushing"
        } else {
            upFrames = if (ang > 160) upFrames + 1 else 0
            if (upFrames >= 3) {
                down = false
                downFrames = 0
                val t = SystemClock.elapsedRealtime()
                if (t - lastPoseRep > 800) { lastPoseRep = t; rep() }
                phaseText.text = "Pastga tushing"
            }
        }
    }

    private fun stopCamera() {
        try { provider?.unbindAll() } catch (_: Throwable) {}
    }

    // ---------------- Natija ----------------

    private fun rep() {
        if (done) return
        count++
        progress()
        try {
            val v = getSystemService(Context.VIBRATOR_SERVICE) as android.os.Vibrator
            if (Build.VERSION.SDK_INT >= 26) v.vibrate(android.os.VibrationEffect.createOneShot(40, 120))
        } catch (_: Throwable) {}
        if (count >= target) finishAlarm(true)
    }

    private fun finishAlarm(success: Boolean) {
        done = true
        AlarmService.stop(this)
        sm.unregisterListener(this)
        stopCamera()
        if (success && !test) Alarm.markDismissed(this)
        if (!success) { finish(); return }
        preview.visibility = View.GONE
        overlay.clear()
        countText.text = "$target / $target ✓"
        phaseText.text = "Barakalla!"
        angleText.text = ""
        hintText.text = "Endi yuzingizni sovuq suv bilan yuving va tahorat oling. Telefonni ochmang."
        modeBtn.text = "Tartibchimni ochish"
        modeBtn.visibility = View.VISIBLE
        modeBtn.setOnClickListener {
            startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            finish()
        }
        handler.postDelayed({ if (!isFinishing) finish() }, 60_000)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (done || test) super.onBackPressed()
    }

    override fun onDestroy() {
        visible = false
        handler.removeCallbacksAndMessages(null)
        sm.unregisterListener(this)
        stopCamera()
        try { detector?.close() } catch (_: Throwable) {}
        executor?.shutdown()
        super.onDestroy()
    }
}

/** Kamera ustida tana skeleti: yelka, son, tizza, to'piq. */
class SkeletonView(c: Context) : View(c) {
    var mirror = true
    private var pose: Pose? = null
    private var iw = 1
    private var ih = 1
    private val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#5BC08A")
        strokeWidth = 10f
        strokeCap = Paint.Cap.ROUND
    }
    private val dot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE }
    private val pairs = listOf(
        PoseLandmark.LEFT_SHOULDER to PoseLandmark.RIGHT_SHOULDER,
        PoseLandmark.LEFT_HIP to PoseLandmark.RIGHT_HIP,
        PoseLandmark.LEFT_SHOULDER to PoseLandmark.LEFT_HIP,
        PoseLandmark.RIGHT_SHOULDER to PoseLandmark.RIGHT_HIP,
        PoseLandmark.LEFT_HIP to PoseLandmark.LEFT_KNEE,
        PoseLandmark.LEFT_KNEE to PoseLandmark.LEFT_ANKLE,
        PoseLandmark.RIGHT_HIP to PoseLandmark.RIGHT_KNEE,
        PoseLandmark.RIGHT_KNEE to PoseLandmark.RIGHT_ANKLE,
        PoseLandmark.LEFT_SHOULDER to PoseLandmark.LEFT_ELBOW,
        PoseLandmark.LEFT_ELBOW to PoseLandmark.LEFT_WRIST,
        PoseLandmark.RIGHT_SHOULDER to PoseLandmark.RIGHT_ELBOW,
        PoseLandmark.RIGHT_ELBOW to PoseLandmark.RIGHT_WRIST,
    )

    fun show(p: Pose, w: Int, h: Int) {
        pose = p
        iw = w
        ih = h
        invalidate()
    }

    fun clear() {
        pose = null
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val p = pose ?: return
        // PreviewView FILL_CENTER bilan bir xil masshtab.
        val s = max(width / iw.toFloat(), height / ih.toFloat())
        val ox = (width - iw * s) / 2
        val oy = (height - ih * s) / 2
        fun x(v: Float): Float { val r = v * s + ox; return if (mirror) width - r else r }
        fun y(v: Float) = v * s + oy
        for ((a, b) in pairs) {
            val la = p.getPoseLandmark(a) ?: continue
            val lb = p.getPoseLandmark(b) ?: continue
            if (la.inFrameLikelihood < 0.5f || lb.inFrameLikelihood < 0.5f) continue
            canvas.drawLine(x(la.position.x), y(la.position.y), x(lb.position.x), y(lb.position.y), line)
        }
        for (l in p.allPoseLandmarks) {
            if (l.inFrameLikelihood < 0.5f || l.landmarkType <= PoseLandmark.RIGHT_EAR) continue
            canvas.drawCircle(x(l.position.x), y(l.position.y), 9f, dot)
        }
    }
}
