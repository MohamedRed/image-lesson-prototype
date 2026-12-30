package com.liive.ride

import android.content.res.Configuration
import androidx.compose.runtime.Composable
import androidx.compose.ui.tooling.preview.Preview

internal object RidePreviewStates {
    private val pool = RideConfig(tier = RideTier.Pool, destinationName = RideFixtures.unionSquare.title)
    val destination = RideUiState()
    val options = RideUiState(
        phase = RidePhase.Options,
        destination = RideFixtures.unionSquare,
        config = pool,
        tripSummary = pool.tripSummary(),
        driver = RideFixtures.driver
    )
    val matching = options.copy(phase = RidePhase.Matching)
    val compact = options.copy(phase = RidePhase.Enroute, carProgress = 0.34f)
    val expanded = compact.copy(carProgress = 0.75f)
    val payment = options.copy(phase = RidePhase.Complete, carProgress = 1f)
    val receipt = payment.copy(paid = true)
    val sos = compact.copy(carProgress = 0.18f, sosPresented = true)
}

@Preview(name = "1 Destination", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideDestinationPreview() {
    RidePreviewContent(RidePreviewStates.destination, darkTheme = true)
}

@Preview(name = "2 Options", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideOptionsPreview() {
    RidePreviewContent(RidePreviewStates.options, darkTheme = true)
}

@Preview(name = "3 Matching", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideMatchingPreview() {
    RidePreviewContent(RidePreviewStates.matching, darkTheme = true)
}

@Preview(name = "4 Enroute Compact", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideEnrouteCompactPreview() {
    RidePreviewContent(RidePreviewStates.compact, darkTheme = true)
}

@Preview(name = "5 Enroute Expanded", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideEnrouteExpandedPreview() {
    RidePreviewContent(RidePreviewStates.expanded, darkTheme = true)
}

@Preview(name = "6 Payment", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RidePaymentPreview() {
    RidePreviewContent(RidePreviewStates.payment, darkTheme = true)
}

@Preview(name = "7 Receipt", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideReceiptPreview() {
    RidePreviewContent(RidePreviewStates.receipt, darkTheme = true)
}

@Preview(name = "8 SOS", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Composable
private fun RideSosPreview() {
    RidePreviewContent(RidePreviewStates.sos, darkTheme = true)
}

@Preview(name = "Light 1 Destination", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightDestinationPreview() {
    RidePreviewContent(RidePreviewStates.destination, darkTheme = false)
}

@Preview(name = "Light 2 Options", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightOptionsPreview() {
    RidePreviewContent(RidePreviewStates.options, darkTheme = false)
}

@Preview(name = "Light 3 Matching", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightMatchingPreview() {
    RidePreviewContent(RidePreviewStates.matching, darkTheme = false)
}

@Preview(name = "Light 4 Enroute Compact", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightEnrouteCompactPreview() {
    RidePreviewContent(RidePreviewStates.compact, darkTheme = false)
}

@Preview(name = "Light 5 Enroute Expanded", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightEnrouteExpandedPreview() {
    RidePreviewContent(RidePreviewStates.expanded, darkTheme = false)
}

@Preview(name = "Light 6 Payment", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightPaymentPreview() {
    RidePreviewContent(RidePreviewStates.payment, darkTheme = false)
}

@Preview(name = "Light 7 Receipt", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightReceiptPreview() {
    RidePreviewContent(RidePreviewStates.receipt, darkTheme = false)
}

@Preview(name = "Light 8 SOS", widthDp = 402, heightDp = 874, uiMode = Configuration.UI_MODE_NIGHT_NO)
@Composable
private fun RideLightSosPreview() {
    RidePreviewContent(RidePreviewStates.sos, darkTheme = false)
}

@Composable
private fun RidePreviewContent(state: RideUiState, darkTheme: Boolean) {
    RideAppContent(state = state, onEvent = {}, darkTheme = darkTheme)
}
