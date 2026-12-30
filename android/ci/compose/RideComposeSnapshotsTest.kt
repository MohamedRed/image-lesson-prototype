package com.liive.ride

import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View.MeasureSpec
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.platform.ComposeView
import java.io.File
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.annotation.LooperMode

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w402dp-h874dp-port-night-xhdpi", application = Application::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@LooperMode(LooperMode.Mode.PAUSED)
class RideComposeSnapshotsTest {
    @Test(timeout = 120_000)
    fun renderPoolPreviews() {
        val output = File(requireNotNull(System.getProperty("ride.snapshot.dir")))
        output.mkdirs()
        val screens = with(RidePreviewStates) {
            mapOf(
                "01-destination" to destination,
                "02-options-pool" to options,
                "03-matching" to matching,
                "04-enroute-compact" to compact,
                "05-enroute-expanded" to expanded,
                "06-payment" to payment,
                "07-receipt" to receipt,
                "08-sos-confirmation" to sos
            )
        }
        println("Starting the preview activity")
        val testThread = Thread.currentThread()
        val diagnostics = kotlin.concurrent.thread(isDaemon = true) {
            try {
                Thread.sleep(30_000)
                testThread.stackTrace.take(32).forEach { println("Preview frame: $it") }
            } catch (_: InterruptedException) {
                // All renders completed within the diagnostic window.
            }
        }
        val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        try {
            val activity = controller.get()
            activity.enableEdgeToEdge()
            val density = activity.resources.displayMetrics.density
            check(density == 2f)
            val width = (402 * density).toInt()
            val height = (874 * density).toInt()
            for ((name, state) in screens) {
                println("Rendering $name")
                val view = ComposeView(activity)
                activity.setContentView(view)
                view.setContent { RideAppContent(state = state, onEvent = {}, darkTheme = true) }
                // Use the initial layout. Idle processing would drive looping animations.
                println("Measuring $name")
                view.measure(
                    MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                    MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY)
                )
                println("Laying out $name")
                view.layout(0, 0, width, height)
                val image = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                println("Drawing $name")
                view.draw(Canvas(image))
                File(output, "$name.png").outputStream().use {
                    check(image.compress(Bitmap.CompressFormat.PNG, 100, it))
                }
                image.recycle()
                view.disposeComposition()
            }
        } finally {
            diagnostics.interrupt()
            controller.pause().stop().destroy()
        }
    }
}
