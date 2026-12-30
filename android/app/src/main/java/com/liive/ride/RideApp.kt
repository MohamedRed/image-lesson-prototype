package com.liive.ride

import androidx.annotation.DrawableRes
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.Dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.liive.ride.designsystem.*
import com.liive.ride.ui.*

@Composable
fun RideApp(viewModel: RideViewModel, darkTheme: Boolean = true) {
    val state by viewModel.state.collectAsStateWithLifecycle()

    RideAppContent(
        state = state,
        onEvent = viewModel::onEvent,
        darkTheme = darkTheme
    )
}

@Composable
internal fun RideAppContent(
    state: RideUiState,
    onEvent: (RideEvent) -> Unit,
    darkTheme: Boolean = true
) {
    LiiveTheme(darkTheme = darkTheme) {
        val topInset = maxOf(RideChromeLayout.topInset, WindowInsets.safeDrawing.asPaddingValues().calculateTopPadding())
        RideLayers(state.sosPresented, onEvent) {
            RideMapCanvas(
                phase = state.phase,
                isMultiLeg = state.config.tier.multiLeg,
                carProgress = state.carProgress,
                destinationName = state.config.destinationName,
                tripSummary = state.tripSummary
            )

            AnimatedVisibility(
                visible = state.phase == RidePhase.Complete,
                enter = fadeIn(),
                exit = fadeOut()
            ) {
                Box(Modifier.fillMaxSize().background(LiiveTheme.colors.scrimSubtle))
            }

            RideTopChrome(
                topInset = topInset,
                state = state,
                onLocate = { onEvent(RideEvent.Locate) },
                onToggleMic = { onEvent(RideEvent.ToggleMic) }
            )

            state.actionNotice?.let { notice ->
                RideActionNoticeBanner(
                    notice = notice,
                    onDismiss = { onEvent(RideEvent.DismissActionNotice) },
                    modifier = Modifier
                        .align(Alignment.TopCenter)
                        .padding(
                            top = topInset + RideChromeLayout.noticeOffset,
                            start = RideChromeLayout.horizontalPadding,
                            end = RideChromeLayout.horizontalPadding
                        )
                )
            }

            if (state.phase == RidePhase.Matching || state.phase == RidePhase.Enroute) {
                LiiveSosButton(
                    size = RideChromeLayout.sosSize,
                    onActivate = { onEvent(RideEvent.PresentSOS(true)) },
                    modifier = Modifier
                        .align(Alignment.TopEnd)
                        .padding(top = RideChromeLayout.sosTopInset(topInset), end = RideChromeLayout.sosEndPadding)
                        .testTag(RideTestTags.SosButton)
                )
            }

            Box(Modifier.align(Alignment.BottomCenter)) {
                when (state.phase) {
                    RidePhase.Destination -> RideDestinationSheet(onEvent)
                    RidePhase.Options -> RideOptionsSheet(state, onEvent)
                    RidePhase.Matching -> RideMatchingSheet(state, onEvent)
                    RidePhase.Enroute -> RideEnrouteSheet(state, onEvent)
                    RidePhase.Complete -> RideCompleteSheet(state, onEvent)
                }
            }
        }
    }
}

@Composable
private fun RideLayers(
    sosPresented: Boolean,
    onEvent: (RideEvent) -> Unit,
    content: @Composable BoxScope.() -> Unit
) {
    Box(Modifier.fillMaxSize().background(LiiveTheme.colors.bg).testTag(RideTestTags.Root)) {
        val background = if (sosPresented) Modifier.clearAndSetSemantics { } else Modifier
        Box(background.fillMaxSize(), content = content)
        if (sosPresented) {
            val close = { onEvent(RideEvent.PresentSOS(false)) }
            RideSOSConfirmation(onEmergency = close, onCancel = close)
        }
    }
}

@Composable
private fun RideTopChrome(topInset: Dp, state: RideUiState, onLocate: () -> Unit, onToggleMic: () -> Unit) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(
                top = topInset,
                start = RideChromeLayout.horizontalPadding,
                end = RideChromeLayout.horizontalPadding
            )
            .testTag(RideTestTags.TopChrome),
        verticalAlignment = Alignment.Top
    ) {
        if (state.phase == RidePhase.Enroute) {
            LiiveGlassPanel(material = GlassMaterial.Thin, shape = LiiveRadius.full, padding = RideChromeLayout.glassPanelPadding) {
                Box(
                    Modifier.padding(
                        horizontal = RideChromeLayout.badgeHorizontalPadding,
                        vertical = RideChromeLayout.badgeVerticalPadding
                    )
                ) {
                    LiiveBadge("Voice connected", BadgeColor.Success, dot = true)
                }
            }
        } else {
            Spacer(Modifier.size(RideChromeLayout.placeholderSize))
        }

        Spacer(Modifier.weight(1f))
        Row(horizontalArrangement = Arrangement.spacedBy(RideChromeLayout.buttonSpacing)) {
            if (state.phase == RidePhase.Enroute) {
                ChromeButton(
                    icon = if (state.micEnabled) RideIcons.Mic else RideIcons.MicOff,
                    tint = if (state.micEnabled) LiiveTheme.colors.text else LiiveTheme.colors.danger,
                    onClick = onToggleMic
                )
            }
            ChromeButton(
                icon = RideIcons.LocationSearching,
                tint = LiiveTheme.colors.accent,
                onClick = onLocate
            )
        }
    }
}

@Composable
private fun RideActionNoticeBanner(
    notice: RideActionNotice,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    val colors = LiiveTheme.colors
    LiiveGlassPanel(
        modifier = modifier.widthIn(max = RideChromeLayout.noticeMaxWidth).clickableNoRipple(onDismiss),
        material = GlassMaterial.Thin,
        shape = LiiveRadius.xl,
        padding = RideChromeLayout.glassPanelPadding
    ) {
        Column(
            Modifier.padding(
                horizontal = RideChromeLayout.noticeHorizontalPadding,
                vertical = RideChromeLayout.noticeVerticalPadding
            ),
            verticalArrangement = Arrangement.spacedBy(RideChromeLayout.noticeTextGap)
        ) {
            Text(notice.title, color = colors.text, style = MaterialTheme.typography.titleSmall)
            Text(notice.message, color = colors.textSecondary, style = MaterialTheme.typography.bodySmall)
        }
    }
}

@Composable
private fun ChromeButton(
    @DrawableRes icon: Int,
    tint: Color,
    onClick: () -> Unit
) {
    LiiveGlassPanel(
        modifier = Modifier.size(RideChromeLayout.buttonSize).clickableNoRipple(onClick),
        material = GlassMaterial.Thin,
        shape = LiiveRadius.full,
        padding = RideChromeLayout.glassPanelPadding
    ) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Icon(painterResource(icon), null, tint = tint, modifier = Modifier.size(RideChromeLayout.buttonIconSize))
        }
    }
}
