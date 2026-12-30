package com.liive.ride

import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.View.MeasureSpec
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.InternalComposeUiApi
import androidx.compose.ui.node.RootForTest
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.sp
import java.io.File
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.Assert.assertEquals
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
    @OptIn(InternalComposeUiApi::class)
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
        withSurface { activity ->
            for ((name, state) in screens) {
                val view = activity.render(state) {}
                val fareLabel = when (state) {
                    RidePreviewStates.options -> "Confirm Pickup · \$9.50"
                    RidePreviewStates.payment -> "Pay \$9.50"
                    else -> null
                }
                if (fareLabel != null) {
                    val root = (view.getChildAt(0) as RootForTest).semanticsOwner.rootSemanticsNode
                    checkNotNull(root.findText(fareLabel)) { "Missing fare action on $name" }
                }
                val image = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
                view.draw(Canvas(image))
                File(output, "$name.png").outputStream().use {
                    check(image.compress(Bitmap.CompressFormat.PNG, 100, it))
                }
                image.recycle()
                view.disposeComposition()
            }
        }
    }

    @OptIn(ExperimentalCoroutinesApi::class)
    @Test(timeout = 120_000)
    fun poolControlsRespondAtReferenceCoordinates() = withSurface { activity ->
        val dispatcher = StandardTestDispatcher()
        val clock = dispatcher.scheduler
        Dispatchers.setMain(dispatcher)
        try {
            val store = RideStateStore(activity)
            val model = RideViewModel(store, MockRideService())
            fun phase(expected: RidePhase) {
                assertEquals(expected, model.state.value.phase)
                assertEquals(expected, store.read().phase)
            }

            // Recreate the surface from the real view model between taps. No clock-driven
            // animations or synthetic RideEvents are needed for these hit tests.
            fun tap(x: Int, y: Int) {
                val view = activity.render(model.state.value, onEvent = model::onEvent)
                val down = SystemClock.uptimeMillis()
                try {
                    for (action in listOf(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)) {
                        val event = MotionEvent.obtain(down, down, action, x * 2f, y * 2f, 0)
                        try {
                            event.source = InputDevice.SOURCE_TOUCHSCREEN
                            check(view.dispatchTouchEvent(event)) { "No touch target at $x, $y" }
                        } finally {
                            event.recycle()
                        }
                    }
                    clock.runCurrent()
                } finally {
                    view.disposeComposition()
                }
            }

            phase(RidePhase.Destination)
            tap(150, 726)
            phase(RidePhase.Options)
            assertEquals(RideFixtures.unionSquare, store.read().destination)
            assertEquals(RideTier.Premium, store.read().config.tier)
            tap(150, 331)
            assertEquals(RideTier.Pool, store.read().config.tier)
            tap(201, 799)
            phase(RidePhase.Matching)
            assertEquals("ride_mock_001", store.read().activeSession?.id)
            clock.advanceTimeBy(RideFlowTiming.MatchingDelayMs + 3_520L)
            clock.runCurrent()
            phase(RidePhase.Enroute)
            assertEquals(RidePreviewStates.compact.carProgress, store.read().carProgress, 0.01f)

            tap(359, 143)
            check(model.state.value.sosPresented)
            // These locations belong to Message and Cancel Ride behind the alert.
            val beforeOutsideTaps = model.state.value
            tap(105, 799)
            tap(296, 799)
            assertEquals(beforeOutsideTaps, model.state.value)
            phase(RidePhase.Enroute)
            tap(201, 526)
            check(!model.state.value.sosPresented)
            phase(RidePhase.Enroute)
            clock.advanceTimeBy(4_720L)
            clock.runCurrent()
            assertEquals(RidePreviewStates.expanded.carProgress, store.read().carProgress, 0.01f)
            clock.advanceUntilIdle()
            phase(RidePhase.Complete)
            check(!store.read().paid)
            tap(201, 767)
            check(store.read().paid)
            tap(201, 799)
            phase(RidePhase.Destination)
            check(!store.read().paid)
        } finally {
            Dispatchers.resetMain()
        }
    }

    @OptIn(InternalComposeUiApi::class)
    @Test(timeout = 60_000)
    fun driverNameFitsCompactAndPixelWidths() = withSurface { activity ->
        val name = RideFixtures.driver.name
        val problems = mutableListOf<String>()
        for (width in listOf(360, 393, 402, 412)) {
            val view = activity.render(RidePreviewStates.compact, width) {}
            try {
                val root = (view.getChildAt(0) as RootForTest).semanticsOwner.unmergedRootSemanticsNode
                val heading = checkNotNull(root.findText(name)) { "Missing driver at ${width}dp" }
                val results = mutableListOf<TextLayoutResult>()
                check(heading.config[SemanticsActions.GetTextLayoutResult].action?.invoke(results) == true)
                val layout = results.single()
                assertEquals(17.sp, layout.layoutInput.style.fontSize)
                val ellipsis = (0 until layout.lineCount).any(layout::isLineEllipsized)
                val end = layout.getLineEnd(layout.lineCount - 1)
                // The semantics paragraph can use the full available width even when Text wraps its content.
                val lines = (0 until layout.lineCount).map {
                    layout.getLineLeft(it).roundToInt() to layout.getLineRight(it).roundToInt()
                }
                val clipped = lines.any { (left, right) -> left < 0 || right > layout.size.width || right <= left }
                if (clipped || layout.didOverflowHeight || ellipsis || end != name.length || (width == 402 && lines.size != 2)) {
                    problems += "${width}dp: size=${layout.size}, lines=$lines, end=$end, " +
                        "ellipsis=$ellipsis, heightOverflow=${layout.didOverflowHeight}"
                }
            } finally {
                view.disposeComposition()
            }
        }
        check(problems.isEmpty()) { problems.joinToString("\n") }
    }

    private fun SemanticsNode.findText(text: String): SemanticsNode? {
        if (config.getOrNull(SemanticsProperties.Text)?.any { it.text == text } == true) return this
        return children.firstNotNullOfOrNull { it.findText(text) }
    }

    private fun ComponentActivity.render(
        state: RideUiState,
        widthDp: Int = 402,
        onEvent: (RideEvent) -> Unit
    ): ComposeView {
        val view = ComposeView(this)
        setContentView(view)
        view.setContent { RideAppContent(state = state, onEvent = onEvent, darkTheme = true) }
        // Use the initial layout. Idle processing would drive looping animations.
        view.measure(
            MeasureSpec.makeMeasureSpec(widthDp * 2, MeasureSpec.EXACTLY),
            MeasureSpec.makeMeasureSpec(1748, MeasureSpec.EXACTLY)
        )
        view.layout(0, 0, view.measuredWidth, view.measuredHeight)
        return view
    }

    private fun withSurface(block: (ComponentActivity) -> Unit) {
        val controller = Robolectric.buildActivity(ComponentActivity::class.java).setup()
        try {
            val activity = controller.get()
            activity.enableEdgeToEdge()
            check(activity.resources.displayMetrics.density == 2f)
            block(activity)
        } finally {
            controller.pause().stop().destroy()
        }
    }
}
