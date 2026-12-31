package io.github.nyan233.airim

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.Person
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.plugin.common.MethodCall

// Reject, cancel and hang up go straight to the running chat engine. Only
// opening the call and answering it require a visible activity.
class CallActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        (context.applicationContext as AirIMApplication).runningNotifications()?.open(intent)
    }
}

// This service owns only the foreground indicator. It never starts a second
// engine or a connection and never resumes capture after a process restart.
class CallMediaService : Service() {
    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val calls = (application as AirIMApplication).runningNotifications()?.calls
        if (calls?.attach(this) != true) stopSelf(startId)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        (application as AirIMApplication).runningNotifications()?.calls?.detach(this)
        super.onDestroy()
    }
}

class CallNotifications(private val app: Context) {
    private val manager = app.getSystemService(NotificationManager::class.java)
    // HyperOS folds invitations with a custom *collapsed* view. It accepts
    // a custom heads-up view paired with standard content and action intents.
    val isXiaomi = Build.MANUFACTURER.equals("Xiaomi", ignoreCase = true) ||
        Build.BRAND.equals("Redmi", ignoreCase = true) ||
        Build.BRAND.equals("POCO", ignoreCase = true)
    private val lock = app.getSystemService(KeyguardManager::class.java)
    private fun locked() = lock.isKeyguardLocked ||
        !app.getSystemService(PowerManager::class.java).isInteractive
    private var current: MethodCall? = null
    private var screen: IncomingCallActivity? = null

    fun invitation(ref: String): MethodCall? = current?.takeIf {
        it.argument<String>("target") == ref && it.argument<String>("stage") == "incoming" &&
            it.time("expiresAt") > System.currentTimeMillis()
    }

    fun attachScreen(activity: IncomingCallActivity, ref: String): Boolean {
        val incoming = invitation(ref) ?: return false
        if (screen !== activity) screen?.finish()
        screen = activity
        activity.render(incoming)
        return true
    }

    fun detachScreen(activity: IncomingCallActivity) {
        if (screen === activity) screen = null
    }
    private var service: CallMediaService? = null
    private var watchingLock = false
    private val lockChanges = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val call = current ?: return
            if (!visible(call)) return
            // Screen-off can precede the actual keyguard transition.
            runCatching {
                post(call, silent = true,
                    locked = intent.action == Intent.ACTION_SCREEN_OFF || locked())
            }
        }
    }

    private fun MethodCall.id() = requireNotNull(argument<Int>("id"))
    private fun MethodCall.time(key: String) = argument<Number>(key)?.toLong() ?: 0L
    private fun MethodCall.actions() = argument<Map<String, List<String>>>("actions").orEmpty()

    fun valid(target: String): Boolean {
        val call = current ?: return false
        return call.argument<String>("target") == target ||
            call.actions().values.any { it.last() == target }
    }

    private fun visible(call: MethodCall) =
        manager.activeNotifications.any { it.tag == null && it.id == call.id() }

    private fun watchLock(enable: Boolean) {
        if (watchingLock == enable) return
        if (enable) {
            val filter = IntentFilter(Intent.ACTION_SCREEN_OFF).apply {
                addAction(Intent.ACTION_USER_PRESENT)
            }
            ContextCompat.registerReceiver(app, lockChanges, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
        } else {
            app.unregisterReceiver(lockChanges)
        }
        watchingLock = enable
    }

    fun show(call: MethodCall) {
        val id = call.id()
        val media = call.argument<Boolean>("mediaReady") == true
        val previous = current
        if (previous != null && previous.id() != id) clear(previous.id())
        if (!media) stopMedia()
        current = call
        screen?.render(call)
        watchLock(call.argument<Boolean>("hideCaller") == true)
        post(call, call.argument<Boolean>("silent") == true, locked())
        if (media && service == null) {
            // Called after getUserMedia succeeds, with the user in the activity.
            // A background start can be denied if the user has already left.
            try {
                app.startService(Intent(app, CallMediaService::class.java))
            } catch (_: IllegalStateException) {
                // Keep the hangup action usable even on restricted devices.
            } catch (_: SecurityException) {
                // Recording permissions can change while the activity pauses.
            }
        }
    }

    private fun post(call: MethodCall, silent: Boolean, locked: Boolean) {
        val owner = service
        if (owner == null) {
            try {
                manager.notify(call.id(), build(call, silent, locked, foreground = false))
            } catch (failure: RuntimeException) {
                // Some devices reject time-sensitive intents. Retry once as
                // a regular invitation, using the same ID and original expiry.
                if (call.argument<String>("stage") != "incoming" || silent ||
                    (failure !is SecurityException && failure !is IllegalArgumentException)) throw failure
                manager.notify(call.id(), build(call, silent, locked, foreground = false, fallback = true))
            }
            return
        }
        val types = ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
            (if (call.argument<Boolean>("video") == true) ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA else 0)
        ServiceCompat.startForeground(owner, call.id(), build(call, silent, locked, foreground = true), types)
    }

    fun attach(owner: CallMediaService): Boolean {
        val call = current ?: return false
        if (call.argument<Boolean>("mediaReady") != true) return false
        return try {
            service = owner
            post(call, silent = true, locked = locked())
            true
        } catch (_: RuntimeException) {
            service = null
            // The notification is still usable if foreground capture is denied.
            false
        }
    }

    fun detach(owner: CallMediaService) {
        if (service === owner) service = null
    }

    private fun stopMedia() {
        service?.let {
            it.stopForeground(Service.STOP_FOREGROUND_REMOVE)
            it.stopSelf()
            service = null
        }
    }

    fun clear(id: Int) {
        if (current?.id() == id) {
            current = null
            screen?.finish()
            screen = null
            watchLock(false)
            stopMedia()
        }
        manager.cancel(id)
    }

    fun actionIntent(target: String, activity: Boolean): Intent =
        Intent(app, if (activity) MainActivity::class.java else CallActionReceiver::class.java).apply {
            action = AirIMNotifications.OPEN
            data = Uri.fromParts("airim-call", target, null)
            putExtra("target", target)
            if (activity) flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }

    fun pending(target: String, activity: Boolean): PendingIntent {
        val intent = actionIntent(target, activity)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return if (activity) PendingIntent.getActivity(app, 0, intent, flags)
            else PendingIntent.getBroadcast(app, 0, intent, flags)
    }

    private fun build(call: MethodCall, silent: Boolean, locked: Boolean, foreground: Boolean,
                      fallback: Boolean = false): Notification {
        val stage = call.argument<String>("stage")
        val hide = locked && call.argument<Boolean>("hideCaller") == true
        val title = call.argument<String>(if (hide) "anonymousTitle" else "title")
        val photo = if (hide) null else call.argument<ByteArray>("avatar")?.let {
            BitmapFactory.decodeByteArray(it, 0, it.size)
        }
        val person = Person.Builder().setName(title).apply {
            if (photo != null) setIcon(IconCompat.createWithBitmap(photo))
        }.build()
        val builder = NotificationCompat.Builder(app, requireNotNull(call.argument<String>("channel")))
            .setSmallIcon(R.drawable.ic_notification)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setContentTitle(title)
            .setContentText(call.argument<String>("body"))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setOnlyAlertOnce(silent)
            .setSilent(silent)
        if (photo != null) builder.setLargeIcon(photo)
        val ref = requireNotNull(call.argument<String>("target"))
        if (stage != "finished") {
            val open = pending(ref, true)
            val incoming = stage == "incoming"
            val entry = if (incoming && locked) IncomingCallActivity.pending(app, ref) else open
            builder.setCategory(NotificationCompat.CATEGORY_CALL).setContentIntent(entry)
            // SystemUI decides between a persistent heads-up and waking the
            // keyguard. Neither route ever grants consent by opening the page.
            if (incoming && !silent && !fallback && call.time("expiresAt") > System.currentTimeMillis()) {
                builder.setFullScreenIntent(IncomingCallActivity.pending(app, ref), true).setOngoing(true)
            }
        }
        val actions = call.actions()
        fun action(key: String) = pending(actions.getValue(key).last(), key == "answer")
        val video = call.argument<Boolean>("video") == true
        if (foreground) {
            builder.setStyle(NotificationCompat.CallStyle.forOngoingCall(
                person, action("hangup")).setIsVideo(video))
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                .setOngoing(true)
        } else if (stage == "incoming") {
            val reject = action("reject")
            val answer = if (locked) IncomingCallActivity.pending(app, ref, answer = true)
                else action("answer")
            val declineLabel = actions.getValue("reject").first()
            val acceptLabel = actions.getValue("answer").first()
            fun incoming(compact: Boolean) = RemoteViews(app.packageName, R.layout.incoming_call).apply {
                setTextViewText(R.id.callerName, title)
                setTextViewText(R.id.callType, call.argument<String>("body"))
                if (photo != null) setImageViewBitmap(R.id.callerPhoto, photo)
                setViewVisibility(R.id.quickActions, if (compact) View.VISIBLE else View.GONE)
                setViewVisibility(R.id.fullActions, if (compact) View.GONE else View.VISIBLE)
                if (compact) {
                    setContentDescription(R.id.quickReject, declineLabel)
                    setContentDescription(R.id.quickAnswer, acceptLabel)
                    setOnClickPendingIntent(R.id.quickReject, reject)
                    setOnClickPendingIntent(R.id.quickAnswer, answer)
                } else {
                    setTextViewText(R.id.rejectText, declineLabel)
                    setTextViewText(R.id.answerText, acceptLabel)
                    setOnClickPendingIntent(R.id.rejectCall, reject)
                    setOnClickPendingIntent(R.id.answerCall, answer)
                }
            }
            if (isXiaomi || fallback) {
                builder.addAction(R.drawable.ic_call_reject, declineLabel, reject)
                    .addAction(R.drawable.ic_call_answer, acceptLabel, answer)
            }
            if (!fallback) {
                val compact = incoming(true)
                builder.setStyle(NotificationCompat.DecoratedCustomViewStyle())
                    .setCustomHeadsUpContentView(compact)
                if (!isXiaomi) {
                    builder.setCustomContentView(compact).setCustomBigContentView(incoming(false))
                }
            }
        } else {
            for ((key, value) in actions) {
                builder.addAction(R.drawable.ic_call_reject, value.first(), action(key))
            }
        }
        val connected = call.time("connectedAt")
        if (connected > 0) builder.setWhen(connected).setUsesChronometer(true).setShowWhen(true)
        val expires = call.time("expiresAt")
        if (expires > 0) builder.setTimeoutAfter((expires - System.currentTimeMillis()).coerceAtLeast(1))
        return builder.build()
    }
}
