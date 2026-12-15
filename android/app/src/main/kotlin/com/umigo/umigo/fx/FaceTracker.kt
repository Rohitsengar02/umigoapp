package com.umigo.umigo.fx

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.hypot

/**
 * Where the face is in a frame, in 0..1 coordinates of the upright frame. Filled either
 * from MediaPipe's 478-point face mesh (preferred) or from GPUPixel's 106 Mars points.
 * mouthOpen is 0 (closed) .. 1 (wide open).
 */
class FacePose(
    val eyeL: FloatArray, val eyeR: FloatArray, val nose: FloatArray, val chin: FloatArray,
    val faceL: FloatArray, val faceR: FloatArray, val lipTop: FloatArray, val lipLow: FloatArray,
    val mouthOpen: Float,
) {
    companion object {
        /** GPUPixel / Mars 106 points (same order as Face++ 106), as x,y pairs. */
        fun fromMars(lm: FloatArray, w: Int, h: Int): FacePose {
            fun p(i: Int) = floatArrayOf(lm[2 * i], lm[2 * i + 1])
            fun d(a: Int, b: Int) = hypot((lm[2 * a] - lm[2 * b]) * w, (lm[2 * a + 1] - lm[2 * b + 1]) * h)
            val eye = d(74, 77).coerceAtLeast(1f)
            val open = (d(98, 102) / eye * 2.2f).coerceIn(0f, 1f)
            return FacePose(p(74), p(77), p(46), p(16), p(0), p(32), p(87), p(93), open)
        }
    }
}

/**
 * MediaPipe Face Landmarker (Apache-2.0) in live-stream mode. Frames go in from the
 * camera thread without waiting; the newest result is kept for the AR masks. Only one
 * frame is in flight at a time, so a slow phone drops frames instead of piling them up.
 */
class FaceTracker(private val ctx: Context) {
    @Volatile var failed = false
    @Volatile var ready = false
    @Volatile var pose: FacePose? = null
    @Volatile var poseAt = 0L
    @Volatile private var busy = false

    private var landmarker: FaceLandmarker? = null
    private var full: Bitmap? = null
    private var small: Bitmap? = null
    private var lastTs = 0L
    private val paint = Paint(Paint.FILTER_BITMAP_FLAG)

    /** Loads the model. Call off the main thread. */
    fun init() {
        try {
            val bytes = ctx.assets.open(MODEL).use { it.readBytes() }
            val model = ByteBuffer.allocateDirect(bytes.size).order(ByteOrder.nativeOrder()).put(bytes)
            model.rewind()
            val base = BaseOptions.builder().setModelAssetBuffer(model).setDelegate(Delegate.CPU).build()
            val opts = FaceLandmarker.FaceLandmarkerOptions.builder()
                .setBaseOptions(base)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setNumFaces(1)
                .setMinFaceDetectionConfidence(0.5f)
                .setMinFacePresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setOutputFaceBlendshapes(true)
                .setResultListener(this::onResult)
                .setErrorListener { e ->
                    busy = false
                    Log.w(TAG, "face landmarker error", e)
                }
                .build()
            landmarker = FaceLandmarker.createFromOptions(ctx, opts)
            ready = true
        } catch (t: Throwable) {
            failed = true
            Log.e(TAG, "MediaPipe face landmarker could not start, using GPUPixel face points", t)
        }
    }

    /** Hands an upright RGBA frame to MediaPipe, downscaled to ~256 px wide. */
    fun submit(rgba: ByteBuffer, w: Int, h: Int) {
        val lm = landmarker ?: return
        if (busy || failed) return
        try {
            var big = full
            if (big == null || big.width != w || big.height != h) {
                big = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                full = big
            }
            rgba.rewind()
            big!!.copyPixelsFromBuffer(rgba)
            rgba.rewind()
            val sw = DETECT_WIDTH.coerceAtMost(w)
            val sh = (h.toFloat() * sw / w).toInt().coerceAtLeast(1)
            var sm = small
            if (sm == null || sm.width != sw || sm.height != sh) {
                sm = Bitmap.createBitmap(sw, sh, Bitmap.Config.ARGB_8888)
                small = sm
            }
            Canvas(sm!!).drawBitmap(big, null, Rect(0, 0, sw, sh), paint)
            val ts = maxOf(SystemClock.uptimeMillis(), lastTs + 1)
            lastTs = ts
            busy = true
            lm.detectAsync(BitmapImageBuilder(sm).build(), ts)
        } catch (t: Throwable) {
            busy = false
            Log.w(TAG, "face landmarker submit failed", t)
        }
    }

    /** The newest face, if it is recent enough to draw on this frame. */
    fun current(): FacePose? = if (SystemClock.uptimeMillis() - poseAt < STALE_MS) pose else null

    private fun onResult(r: FaceLandmarkerResult, @Suppress("UNUSED_PARAMETER") img: MPImage) {
        busy = false
        val faces = r.faceLandmarks()
        if (faces.isEmpty() || faces[0].size < 468) {
            pose = null
            return
        }
        val f = faces[0]
        fun p(i: Int) = floatArrayOf(f[i].x(), f[i].y())
        fun mid(a: Int, b: Int) = floatArrayOf((f[a].x() + f[b].x()) / 2f, (f[a].y() + f[b].y()) / 2f)
        var open = -1f
        val shapes = r.faceBlendshapes()
        if (shapes.isPresent && shapes.get().isNotEmpty()) {
            shapes.get()[0].firstOrNull { it.categoryName() == "jawOpen" }?.let { open = it.score() }
        }
        if (open < 0f) {
            val eye = hypot(f[33].x() - f[263].x(), f[33].y() - f[263].y()).coerceAtLeast(1e-4f)
            open = (hypot(f[13].x() - f[14].x(), f[13].y() - f[14].y()) / eye * 2.2f).coerceIn(0f, 1f)
        }
        // image-left eye first, to match the Mars order
        pose = FacePose(
            eyeL = mid(33, 133), eyeR = mid(362, 263), nose = p(1), chin = p(152),
            faceL = p(234), faceR = p(454), lipTop = p(0), lipLow = p(17), mouthOpen = open,
        )
        poseAt = SystemClock.uptimeMillis()
    }

    fun close() {
        try { landmarker?.close() } catch (_: Throwable) {}
        landmarker = null
    }

    companion object {
        const val TAG = "UmiFace"
        const val MODEL = "mediapipe/face_landmarker.task"
        const val DETECT_WIDTH = 256
        const val STALE_MS = 400L
    }
}
