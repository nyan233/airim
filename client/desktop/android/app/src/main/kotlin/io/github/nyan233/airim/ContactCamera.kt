package io.github.nyan233.airim

import android.graphics.Bitmap
import android.graphics.Matrix
import android.util.Size
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import io.flutter.plugin.common.MethodChannel

/** CameraX owns the camera lifecycle. Only encode frames requested by the foreground dialog. */
class ContactCamera(private val activity: MainActivity) {
    private val executor = Executors.newSingleThreadExecutor()
    private var requested = AtomicBoolean()
    private var starting: MethodChannel.Result? = null
    private var pending: MethodChannel.Result? = null
    private var provider: ProcessCameraProvider? = null
    private var analysis: ImageAnalysis? = null

    fun start(result: MethodChannel.Result) {
        stop()
        starting = result
        val future = try {
            ProcessCameraProvider.getInstance(activity)
        } catch (_: Exception) {
            starting = null
            return result.error("camera", null, null)
        }
        future.addListener({
            if (starting !== result) return@addListener
            starting = null
            try {
                val cameras = future.get()
                val selector = if (cameras.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA))
                    CameraSelector.DEFAULT_BACK_CAMERA else CameraSelector.DEFAULT_FRONT_CAMERA
                val reader = ImageAnalysis.Builder()
                    .setResolutionSelector(ResolutionSelector.Builder()
                        .setResolutionStrategy(ResolutionStrategy(Size(1280, 720),
                            ResolutionStrategy.FALLBACK_RULE_CLOSEST_LOWER_THEN_HIGHER))
                        .build())
                    .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                    .build()
                provider = cameras
                analysis = reader
                // A late callback from an unbound reader must not consume the next session's request.
                val request = AtomicBoolean()
                requested = request
                reader.setAnalyzer(executor) { image ->
                    try {
                        if (request.getAndSet(false)) {
                            val bytes = runCatching { jpeg(image) }.getOrNull()
                            activity.runOnUiThread {
                                if (analysis === reader) {
                                    val reply = pending
                                    pending = null
                                    if (bytes == null) reply?.error("camera", null, null)
                                    else reply?.success(bytes)
                                }
                            }
                        }
                    } finally {
                        image.close()
                    }
                }
                cameras.bindToLifecycle(activity, selector, reader)
                result.success(null)
            } catch (_: Exception) {
                stop()
                result.error("camera", null, null)
            }
        }, ContextCompat.getMainExecutor(activity))
    }

    private fun jpeg(image: ImageProxy): ByteArray {
        val raw = image.toBitmap()
        val rotation = image.imageInfo.rotationDegrees
        val upright = if (rotation == 0) raw else Bitmap.createBitmap(
            raw, 0, 0, raw.width, raw.height, Matrix().apply { postRotate(rotation.toFloat()) }, true)
        if (raw !== upright) raw.recycle()
        try {
            val bytes = ByteArrayOutputStream()
            check(upright.compress(Bitmap.CompressFormat.JPEG, 88, bytes))
            return bytes.toByteArray()
        } finally {
            upright.recycle()
        }
    }

    fun frame(result: MethodChannel.Result) {
        if (analysis == null || pending != null) return result.error("camera", null, null)
        pending = result
        requested.set(true)
    }

    fun stop() {
        requested.set(false)
        starting?.error("cancelled", null, null)
        starting = null
        pending?.success(null)
        pending = null
        analysis?.let {
            it.clearAnalyzer()
            provider?.unbind(it)
        }
        analysis = null
        provider = null
    }

    fun close() {
        executor.shutdown()
    }
}
