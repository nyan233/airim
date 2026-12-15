package io.airim.airimDesktop

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
