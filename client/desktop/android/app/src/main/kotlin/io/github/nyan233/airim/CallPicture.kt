package io.github.nyan233.airim

import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.os.Build
import android.util.Rational
import io.flutter.plugin.common.MethodChannel

// The activity can be recreated independently of the single Flutter engine.
// Retain only the scoped end action across attachments, never a media session.
class CallPicture(
    private val channel: MethodChannel,
    private val calls: CallNotifications,
) {
    private var activity: MainActivity? = null
    private var target: String? = null
    private var label: String? = null
    private var active = false

    fun valid(action: String) = target == action

    fun attach(host: MainActivity) {
        if (Build.VERSION.SDK_INT < 26 ||
            !host.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return
        activity = host
        configure(host)
        changed(host, host.isInPictureInPictureMode)
    }

    fun detach(host: MainActivity) {
        if (host !== activity) return
        activity = null
        if (active) {
            active = false
            channel.invokeMethod("pictureChanged", false)
        }
    }

    fun update(action: String?, title: String?) {
        target = action
        label = title
        val host = activity ?: return
        configure(host)
        if (action == null && active && !host.isFinishing) host.finish()
    }

    fun changed(host: MainActivity, inside: Boolean) {
        if (host !== activity) return
        active = inside
        channel.invokeMethod("pictureChanged", inside)
        // The peer can hang up between a Home gesture and Android's callback.
        if (inside && target == null && !host.isFinishing) host.finish()
    }

    fun leaving(host: MainActivity) {
        if (Build.VERSION.SDK_INT !in 26..30 || host !== activity ||
            target == null || active || host.isFinishing) return
        try {
            host.enterPictureInPictureMode(params(host))
        } catch (_: RuntimeException) {
            // Device policy can disable PiP. The shade still has Hang up.
        }
    }

    private fun configure(host: MainActivity) {
        if (Build.VERSION.SDK_INT < 26 || host.isFinishing) return
        try {
            host.setPictureInPictureParams(params(host))
        } catch (_: RuntimeException) {
            // An OEM may expose the feature but not permit it in this window.
        }
    }

    @androidx.annotation.RequiresApi(26)
    private fun params(host: MainActivity): PictureInPictureParams {
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        val actions = mutableListOf<RemoteAction>()
        target?.let { action ->
            val icon = Icon.createWithResource(host, R.drawable.ic_call_reject)
            val title = requireNotNull(label)
            actions.add(RemoteAction(icon, title, title, calls.pending(action, false)))
        }
        builder.setActions(actions)
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setAutoEnterEnabled(target != null)
            builder.setSeamlessResizeEnabled(false)
        }
        return builder.build()
    }
}
