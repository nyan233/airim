package io.github.nyan233.airim

import android.Manifest
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.net.Uri
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

// Only create a chat engine for an actual launch. An FCM wake-up must never
// open the SQLite database or start a second MQTT session.
class AirIMApplication : Application() {
    val chatEngine by lazy { FlutterEngine(this).also { engine ->
        EventChannel(engine.dartExecutor.binaryMessenger, "airim/call_network")
            .setStreamHandler(CallNetwork(this))
    } }
    private val noticeHost = lazy { AirIMNotifications(this, chatEngine.dartExecutor.binaryMessenger) }
    val notifications by noticeHost

    // An old action from a terminated process cannot start a new chat engine.
    fun runningNotifications() = if (noticeHost.isInitialized()) notifications else null
}

// Keep only an application reference. The shared chat engine outlives an
// Activity recreation, but the callback is needed only during a call.
private class CallNetwork(context: Context) : EventChannel.StreamHandler {
    private val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val main = Handler(Looper.getMainLooper())
    private var callback: ConnectivityManager.NetworkCallback? = null
    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        if (Build.VERSION.SDK_INT < 24) return
        onCancel(null)
        val listener = object : ConnectivityManager.NetworkCallback() {
            private fun notifyChange() {
                main.post { if (callback === this) events.success(true) }
            }
            override fun onAvailable(network: Network) = notifyChange()
            override fun onLost(network: Network) = notifyChange()
        }
        manager.registerDefaultNetworkCallback(listener)
        callback = listener
    }
    override fun onCancel(arguments: Any?) {
        callback?.let { manager.unregisterNetworkCallback(it) }
        callback = null
    }
}

class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        (application as AirIMApplication).chatEngine

    override fun shouldDestroyEngineWithHost() = false

    override fun onCreate(savedInstanceState: Bundle?) {
        val engine = (application as AirIMApplication).chatEngine
        val notifications = (application as AirIMApplication).notifications
        val running = engine.dartExecutor.isExecutingDart
        super.onCreate(savedInstanceState)
        notifications.picture.attach(this)
        if (savedInstanceState == null) notifications.open(intent)
        // A launch after the last Activity was destroyed attaches to the
        // still-running engine. Its plugins need the tap as a new intent.
        if (running && savedInstanceState == null && intent.extras != null) {
            engine.activityControlSurface.onNewIntent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        (application as AirIMApplication).notifications.open(intent)
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        (application as AirIMApplication).notifications.picture.leaving(this)
    }

    override fun onPictureInPictureModeChanged(active: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(active, config)
        (application as AirIMApplication).notifications.picture.changed(this, active)
    }

    private val camera by lazy { ContactCamera(this) }
    private var permission: MethodChannel.Result? = null
    private var destination: MethodChannel.Result? = null
    private var selected: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "airim/contact_camera")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        if (checkSelfPermission(Manifest.permission.CAMERA) ==
                            PackageManager.PERMISSION_GRANTED) {
                            camera.start(result)
                        } else if (permission == null) {
                            permission = result
                            requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA)
                        } else {
                            result.error("busy", null, null)
                        }
                    }
                    "frame" -> camera.frame(result)
                    "stop" -> {
                        stopCamera()
                        result.success(null)
                    }
                    "chooseDestination" -> {
                        if (destination != null) {
                            result.error("busy", null, null)
                        } else {
                            selected = null
                            destination = result
                            try {
                                startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = "image/png"
                                    putExtra(Intent.EXTRA_TITLE, "AirIM-QR.png")
                                }, SAVE)
                            } catch (_: Exception) {
                                destination = null
                                result.error("save", null, null)
                            }
                        }
                    }
                    "save" -> {
                        // Only write to the document explicitly selected in this activity.
                        val uri = selected
                        selected = null
                        val png = call.arguments as? ByteArray
                        if (uri == null || png == null) {
                            result.error("save", null, null)
                        } else {
                            Thread {
                                try {
                                    requireNotNull(contentResolver.openOutputStream(uri, "wt"))
                                        .use { it.write(png) }
                                    runOnUiThread { result.success(null) }
                                } catch (_: Exception) {
                                    runOnUiThread { result.error("save", null, null) }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        if (code != CAMERA) return super.onRequestPermissionsResult(code, permissions, grants)
        val result = permission ?: return
        permission = null
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            camera.start(result)
        } else {
            result.error("permission", null, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE) return super.onActivityResult(requestCode, resultCode, data)
        val result = destination ?: return
        destination = null
        selected = if (resultCode == RESULT_OK) data?.data else null
        result.success(selected != null)
    }

    private fun stopCamera() {
        permission?.error("cancelled", null, null)
        permission = null
        camera.stop()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        (application as AirIMApplication).notifications.picture.detach(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "airim/contact_camera")
            .setMethodCallHandler(null)
        stopCamera()
        camera.close()
        destination?.success(false)
        destination = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private companion object {
        const val CAMERA = 42110
        const val SAVE = 42111
    }
}
