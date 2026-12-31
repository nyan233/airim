package io.github.nyan233.airim

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.view.WindowManager
import android.widget.Chronometer
import android.widget.ImageView
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import io.flutter.plugin.common.MethodCall

/** A private task above the keyguard. No chat view, Flutter engine or credentials. */
class IncomingCallActivity : Activity() {
    private val host get() = (application as AirIMApplication).runningNotifications()
    private val keyguard by lazy { getSystemService(KeyguardManager::class.java) }
    private var reference = ""
    private var answerRequested = false
    private var unlocking = false
    private val timeout = Runnable { finish() }
    private lateinit var root: View
    private lateinit var timer: Chronometer

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        setContentView(R.layout.locked_call)
        root = findViewById(R.id.ringScreen)
        timer = findViewById(R.id.ringTime)
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val safe = insets.getInsets(WindowInsetsCompat.Type.systemBars() or
                WindowInsetsCompat.Type.displayCutout())
            view.setPadding(safe.left, safe.top, safe.right, safe.bottom)
            insets
        }
        bind(intent, savedInstanceState == null)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        bind(intent, true)
    }

    @Suppress("DEPRECATION")
    private fun bind(intent: Intent, fresh: Boolean) {
        val ref = intent.getStringExtra(REF) ?: return finish()
        val calls = host?.calls ?: return finish()
        val invitation = calls.invitation(ref) ?: return finish()
        reference = ref
        answerRequested = fresh && intent.action == ANSWER
        unlocking = false
        applyColors(invitation)
        if (!calls.attachScreen(this, ref)) return finish()

        // Check the in-memory reference and deadline before lighting up the screen.
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        if (answerRequested && !isFinishing) {
            answerRequested = false
            answer()
        }
    }

    private fun applyColors(call: MethodCall) {
        val colors = call.argument<Map<String, Number>>("colors")
        val surface = colors?.get("surface")?.toInt() ?: 0xff202729.toInt()
        val ink = colors?.get("ink")?.toInt() ?: 0xffecf3f1.toInt()
        val secondary = colors?.get("secondary")?.toInt() ?: 0xffb2bfbe.toInt()
        root.setBackgroundColor(surface)
        val controls = WindowCompat.getInsetsController(window, root)
        controls.isAppearanceLightStatusBars = android.graphics.Color.red(surface) > 160
        controls.isAppearanceLightNavigationBars = controls.isAppearanceLightStatusBars
        for (id in listOf(R.id.ringBrand, R.id.ringName, R.id.ringTime,
                R.id.ringRejectText, R.id.ringAnswerText)) {
            findViewById<TextView>(id).setTextColor(ink)
        }
        findViewById<TextView>(R.id.ringStatus).setTextColor(secondary)
        findViewById<TextView>(R.id.ringHint).setTextColor(secondary)
    }

    fun render(call: MethodCall) {
        val stage = call.argument<String>("stage")
        if (isFinishing || call.argument<String>("target") != reference ||
            stage == "finished" || stage == "outgoing") return finish()
        val ringing = stage == "incoming" || stage == "answering"
        root.removeCallbacks(timeout)
        if (ringing) {
            val left = (call.argument<Number>("expiresAt")?.toLong() ?: 0) - System.currentTimeMillis()
            if (left <= 0) return finish()
            root.postDelayed(timeout, left)
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        val hidden = call.argument<Boolean>("hideCaller") == true
        findViewById<TextView>(R.id.ringName).text =
            call.argument<String>(if (hidden) "anonymousTitle" else "title")
        findViewById<TextView>(R.id.ringStatus).text = call.argument<String>("body")
        val avatar = findViewById<ImageView>(R.id.ringAvatar)
        avatar.background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(0xff07875b.toInt())
        }
        avatar.clipToOutline = true
        val photo = if (hidden) null else call.argument<ByteArray>("avatar")?.let {
            BitmapFactory.decodeByteArray(it, 0, it.size)
        }
        if (photo == null) avatar.setImageResource(R.mipmap.ic_launcher)
        else avatar.setImageBitmap(photo)
        val since = call.argument<Number>("connectedAt")?.toLong() ?: 0
        if (since > 0) {
            timer.base = SystemClock.elapsedRealtime() - (System.currentTimeMillis() - since).coerceAtLeast(0)
            timer.visibility = View.VISIBLE
            timer.start()
        } else {
            timer.stop()
            timer.visibility = View.GONE
        }
        val buttons = call.argument<Map<String, List<String>>>("actions").orEmpty()
        val decline = buttons[if (ringing) "reject" else "hangup"]
        val pickup = buttons["answer"]
        val hint = findViewById<TextView>(R.id.ringHint)
        hint.text = if (pickup != null && needsUnlock(call)) call.argument<String>("unlockHint") else null
        hint.visibility = if (hint.text.isNullOrEmpty()) View.GONE else View.VISIBLE
        findViewById<View>(R.id.ringGap).visibility = if (pickup == null) View.GONE else View.VISIBLE
        button(R.id.ringReject, R.id.ringRejectText, decline) {
            val target = decline?.last() ?: return@button
            val notices = host ?: return@button
            notices.open(notices.calls.actionIntent(target, false))
            finish()
        }
        button(R.id.ringAnswer, R.id.ringAnswerText, pickup) { answer() }
    }

    private fun button(viewId: Int, textId: Int, action: List<String>?, tap: () -> Unit) {
        val control = findViewById<View>(viewId)
        control.visibility = if (action == null) View.GONE else View.VISIBLE
        control.isEnabled = action != null
        control.contentDescription = action?.first()
        findViewById<TextView>(textId).text = action?.first()
        control.setOnClickListener { if (!isFinishing && !unlocking) tap() }
    }

    private fun needsUnlock(call: MethodCall) = call.argument<Boolean>("video") == true ||
        checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED

    private fun answer() {
        val notifications = host ?: return finish()
        val call = notifications.calls.invitation(reference) ?: return finish()
        val target = call.argument<Map<String, List<String>>>("actions")?.get("answer")?.last()
            ?: return finish()
        if (!needsUnlock(call)) {
            findViewById<View>(R.id.ringAnswer).isEnabled = false
            notifications.answerVoice(target)
            return
        }

        // Video (and a first-time microphone permission prompt) belongs to
        // the normal activity. Never grant consent just because the device woke.
        val expected = reference
        fun resumeCall() {
            if (isFinishing || isDestroyed || expected != reference ||
                notifications.calls.invitation(expected) == null) return
            startActivity(notifications.calls.actionIntent(target, true)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            finish()
        }
        if (Build.VERSION.SDK_INT >= 26 && (keyguard.isKeyguardLocked || keyguard.isDeviceLocked)) {
            unlocking = true
            keyguard.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
                    unlocking = false
                    if (!keyguard.isDeviceLocked) resumeCall()
                }
                override fun onDismissCancelled() { unlocking = false }
                override fun onDismissError() { unlocking = false }
            })
        } else {
            resumeCall()
        }
    }

    override fun onDestroy() {
        root.removeCallbacks(timeout)
        timer.stop()
        host?.calls?.detachScreen(this)
        super.onDestroy()
    }

    companion object {
        private const val REF = "callRef"
        private const val ANSWER = "io.github.nyan233.airim.ANSWER_LOCKED_CALL"
        fun pending(app: android.content.Context, ref: String, answer: Boolean = false): PendingIntent {
            val intent = Intent(app, IncomingCallActivity::class.java).apply {
                action = if (answer) ANSWER else "io.github.nyan233.airim.SHOW_LOCKED_CALL"
                data = Uri.fromParts("airim-ring", ref, null)
                putExtra(REF, ref)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
            }
            return PendingIntent.getActivity(app, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
    }
}
