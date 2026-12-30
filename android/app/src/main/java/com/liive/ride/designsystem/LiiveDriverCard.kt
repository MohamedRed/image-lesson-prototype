//  LiiveDriverCard.kt  ·  Liive Ride DS (Compose)  ·  mirrors components/ride/DriverCard
//  Composes LiiveAvatar + LiiveRatingStars.
package com.liive.ride.designsystem

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.constrainHeight
import androidx.compose.ui.unit.constrainWidth
import androidx.compose.ui.unit.sp

@Composable
fun LiiveDriverCard(
    name: String,
    rating: Double? = null,
    vehicle: String? = null,
    plate: String? = null,
    eta: String? = null,
    speaking: Boolean = false,
    avatarPainter: Painter? = null,
    trailing: @Composable (() -> Unit)? = null,
) {
    val c = LiiveTheme.colors
    Row(
        Modifier
            .shadow(LiiveElevation.card, LiiveRadius.lg)
            .clip(LiiveRadius.lg)
            .background(c.surface)
            .padding(LiiveDriverCardLayout.CardPadding),
        verticalAlignment = Alignment.CenterVertically
    ) {
        LiiveAvatar(name = name, size = LiiveDriverCardLayout.AvatarSize, ring = speaking, image = avatarPainter)
        Column(Modifier.weight(1f).padding(start = LiiveDriverCardLayout.AvatarGap)) {
            DriverHeading(name, rating)
            if (vehicle != null || plate != null) {
                Row(Modifier.fillMaxWidth().padding(top = LiiveDriverCardLayout.SecondaryLineTopPadding)) {
                    if (vehicle != null) {
                        Text(
                            vehicle,
                            color = c.textSecondary,
                            style = LiiveSheetMeta,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f, fill = false)
                        )
                    }
                    if (vehicle != null && plate != null) {
                        Text(" · ", color = c.textSecondary, style = LiiveSheetMeta)
                    }
                    if (plate != null) {
                        Text(
                            plate,
                            color = c.text,
                            fontWeight = FontWeight.SemiBold,
                            style = LiiveSheetMeta.copy(letterSpacing = LiiveDriverCardLayout.PlateLetterSpacing),
                            maxLines = 1
                        )
                    }
                }
            }
        }
        if (eta != null) {
            Column(
                modifier = Modifier.padding(start = LiiveDriverCardLayout.EtaGap),
                horizontalAlignment = Alignment.End,
                verticalArrangement = Arrangement.spacedBy(LiiveDriverCardLayout.TextSpacing)
            ) {
                Text(eta, color = c.accent, style = MaterialTheme.typography.headlineMedium.sheetLineHeight().tabularNumbers())
                Text(
                    "away",
                    color = c.textSecondary,
                    style = MaterialTheme.typography.labelSmall.sheetLineHeight().copy(
                        lineHeightStyle = LineHeightStyle(LineHeightStyle.Alignment.Top, LineHeightStyle.Trim.None)
                    )
                )
            }
        }
        if (trailing != null) {
            Spacer(Modifier.width(LiiveDriverCardLayout.ActionGap))
            trailing()
        }
    }
}

@Composable
private fun DriverHeading(name: String, rating: Double?) {
    val c = LiiveTheme.colors
    Layout(content = {
        Text(
            name,
            color = c.text,
            style = MaterialTheme.typography.titleLarge,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis
        )
        if (rating != null) LiiveRatingStars(value = rating, size = LiiveDriverCardLayout.RatingStarSize)
    }) { children, constraints ->
        val title = children.first()
        val stars = children.getOrNull(1)?.measure(constraints.copy(minWidth = 0, minHeight = 0))
        val gap = LiiveDriverCardLayout.TitleRatingSpacing.roundToPx()
        val starWidth = stars?.width ?: 0
        val available = constraints.maxWidth - starWidth - gap
        val inline = stars != null && available >= title.minIntrinsicWidth(constraints.maxHeight)
        val widthLimit = if (inline && constraints.hasBoundedWidth) available else constraints.maxWidth
        val text = title.measure(constraints.copy(minWidth = 0, maxWidth = widthLimit))
        val starHeight = stars?.height ?: 0
        val height = if (inline) maxOf(text.height, starHeight) else text.height + starHeight
        val width = if (inline) text.width + gap + starWidth else maxOf(text.width, starWidth)
        layout(constraints.constrainWidth(width), constraints.constrainHeight(height)) {
            text.placeRelative(0, if (inline) (height - text.height) / 2 else 0)
            if (inline) {
                stars?.placeRelative(text.width + gap, (height - starHeight) / 2)
            } else {
                stars?.placeRelative(0, text.height)
            }
        }
    }
}

private object LiiveDriverCardLayout {
    val AvatarGap = LiiveSpacing.l
    val EtaGap = LiiveSpacing.s
    val ActionGap = LiiveSpacing.m
    val TitleRatingSpacing = LiiveSpacing.xs + LiiveSpacing.xs2
    val TextSpacing = LiiveSpacing.xs2
    val AvatarSize = LiiveControl.lg + LiiveSpacing.xs2
    val RatingStarSize = LiiveSpacing.m + LiiveSpacing.xs2 / 2
    val SecondaryLineTopPadding = LiiveSpacing.xs2
    val PlateLetterSpacing = (LiiveSpacing.xs2.value / 4).sp
    val CardPadding = LiiveSpacing.m + LiiveSpacing.xs2
}
