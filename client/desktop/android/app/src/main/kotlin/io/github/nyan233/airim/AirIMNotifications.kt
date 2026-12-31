package io.github.nyan233.airim

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

// FCM posts with ID 0 and the conversation tag. A unique Intent URI keeps
// Android from reusing one PendingIntent (and click target) for every chat.
class AirIMNotifications(private val app: Context, messenger: BinaryMessenger) {
    val calls = CallNotifications(app)
    private val channel = MethodChannel(messenger, "airim/notifications")
    val picture = CallPicture(channel, calls)
    private val manager = app.getSystemService(NotificationManager::class.java)
    private var ready = false
    private var pending: String? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initial" -> {
                    ready = true
                    result.success(pending)
                    pending = null
                }
                "batteryExempt" -> result.success(batteryExempt())
                "lockCallSettings" -> result.success(mapOf(
                    "fullScreen" to if (Build.VERSION.SDK_INT >= 34) manager.canUseFullScreenIntent() else null,
                    "xiaomi" to calls.isXiaomi,
                    "quiet" to (manager.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL)
                ))
                "fullScreenSettings" -> {
                    val page = if (Build.VERSION.SDK_INT >= 34) {
                        Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, packageUri)
                    } else null
                    openSettings(result, page)
                }
                "xiaomiCallSettings" -> {
                    val page = Intent("miui.intent.action.APP_PERM_EDITOR")
                        .setPackage("com.miui.securitycenter")
                        .putExtra("extra_pkgname", app.packageName)
                    openSettings(result, page)
                }
                "callPicture" -> {
                    picture.update(call.argument<String>("target"), call.argument<String>("label"))
                    result.success(null)
                }
                "batterySettings" -> {
                    val request = call.argument<Boolean>("request") == true
                    val prompt = if (request && !batteryExempt()) {
                        Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, packageUri)
                    } else null
                    openSettings(result, prompt)
                }
                "alertSettings" -> {
                    val page = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, app.packageName)
                            .putExtra(Settings.EXTRA_CHANNEL_ID, call.argument<String>("channel"))
                    } else null
                    openSettings(result, page)
                }
                "showCall", "clearCall" -> try {
                    if (call.method == "showCall") calls.show(call)
                    else calls.clear(call.arguments as Int)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("call_notification_failed", e.javaClass.simpleName, null)
                }
                "show" -> try {
                    val tag = requireNotNull(call.argument<String>("tag"))
                    val silent = call.argument<Boolean>("silent") == true
                    if (!silent || manager.activeNotifications.any { it.id == 0 && it.tag == tag }) {
                        val intent = Intent(app, MainActivity::class.java).apply {
                            action = OPEN
                            data = Uri.fromParts("airim-notification", tag, null)
                            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                            putExtra("target", call.argument<String>("target"))
                        }
                        val tap = PendingIntent.getActivity(app, 0, intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                        val notice = NotificationCompat.Builder(app, requireNotNull(call.argument<String>("channel")))
                            .setSmallIcon(R.drawable.ic_notification)
                            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                            .setContentTitle(call.argument<String>("title"))
                            .setContentText(call.argument<String>("body"))
                            .setPriority(NotificationCompat.PRIORITY_HIGH)
                            .setAutoCancel(true)
                            .setContentIntent(tap)
                            .setSilent(silent)
                            .setOnlyAlertOnce(silent)
                        call.argument<ByteArray>("avatar")?.let {
                            notice.setLargeIcon(BitmapFactory.decodeByteArray(it, 0, it.size))
                        }
                        manager.notify(tag, 0, notice.build())
                    }
                    result.success(null)
                } catch (_: Exception) {
                    result.error("notification_failed", null, null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private val packageUri get() = Uri.fromParts("package", app.packageName, null)

    private fun batteryExempt(): Boolean =
        app.getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(app.packageName)

    private fun openSettings(result: MethodChannel.Result, page: Intent?) {
        // Application context: start a separate settings task, never a service.
        for (intent in listOfNotNull(page, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri))) {
            try {
                app.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                result.success(null)
                return
            } catch (_: android.content.ActivityNotFoundException) {
                // Some manufacturers replace or omit individual settings pages.
            } catch (_: SecurityException) {
                // A vendor may only expose the application-details page.
            }
        }
        result.error("settings_unavailable", null, null)
    }

    fun open(intent: Intent) {
        if (intent.action != OPEN) return
        val target = intent.getStringExtra("target") ?: return
        if (target.startsWith("call/") && !calls.valid(target) && !picture.valid(target)) return
        if (ready) channel.invokeMethod("open", target) else pending = target
    }

    // Only an in-process click in the private lock screen can use this
    // callback. Neither a notification launch nor an exported intent can.
    fun answerVoice(target: String) {
        if (ready && calls.valid(target)) channel.invokeMethod("lockedVoiceAnswer", target)
    }

    companion object {
        const val OPEN = "io.github.nyan233.airim.OPEN_NOTIFICATION"
    }
}
