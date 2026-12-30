package com.liive.ride

import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Looper
import android.view.View.MeasureSpec
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.platform.ComposeView
import java.io.File
import java.time.Duration
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.annotation.LooperMode

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w402dp-h874dp-port-night-xhdpi", application = Application::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@LooperMode(LooperMode.Mode.PAUSED)
class RideComposeSnapshotsTest {
    @Test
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
        val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        try {
            val activity = controller.get()
            activity.enableEdgeToEdge()
            val density = activity.resources.displayMetrics.density
            check(density == 2f)
            val width = (402 * density).toInt()
            val height = (874 * density).toInt()
            for ((name, state) in screens) {
                val view = ComposeView(activity)
                activity.setContentView(view)
                view.setContent { RideAppContent(state = state, onEvent = {}, darkTheme = true) }
                // Advance a bounded number of frames. Radar and SOS animations never idle.
                shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(480))
                view.measure(
                    MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                    MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY)
                )
                view.layout(0, 0, width, height)
                val image = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                view.draw(Canvas(image))
                File(output, "$name.png").outputStream().use {
                    check(image.compress(Bitmap.CompressFormat.PNG, 100, it))
                }
                image.recycle()
                view.disposeComposition()
            }
        } finally {
            controller.pause().stop().destroy()
        }
    }
}
