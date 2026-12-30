//  Type.kt
//  Liive Ride — "TIDE" typography (Jetpack Compose)
//  Typeface: bundled Schibsted Grotesk variable font.
package com.liive.ride.designsystem

import androidx.compose.material3.Typography
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.sp
import com.liive.ride.R

@OptIn(ExperimentalTextApi::class)
private fun schibsted(weight: FontWeight) = Font(
    resId = R.font.schibsted_grotesk_variable,
    weight = weight,
    variationSettings = FontVariation.Settings(FontVariation.weight(weight.weight))
)

val SchibstedGrotesk = FontFamily(
    schibsted(FontWeight.Normal),
    schibsted(FontWeight.Medium),
    schibsted(FontWeight.SemiBold),
    schibsted(FontWeight.Bold),
)

private fun sg(size: Int, line: Int, weight: FontWeight, tracking: Double) = TextStyle(
    fontFamily = SchibstedGrotesk,
    fontWeight = weight,
    fontSize = size.sp,
    lineHeight = line.sp,
    lineHeightStyle = LineHeightStyle(
        alignment = LineHeightStyle.Alignment.Center,
        trim = LineHeightStyle.Trim.None
    ),
    letterSpacing = tracking.sp,
)

fun TextStyle.tabularNumbers(): TextStyle = copy(fontFeatureSettings = "tnum")

// iOS-derived scale (size / line / tracking in pt). Material3 slot mapping:
val LiiveType = Typography(
    displayLarge   = sg(34, 40, FontWeight.Bold, -0.8),   // Large Title
    headlineLarge  = sg(28, 34, FontWeight.Bold, -0.6),   // Title 1
    headlineMedium = sg(22, 28, FontWeight.Bold, -0.5),   // Title 2
    headlineSmall  = sg(20, 25, FontWeight.SemiBold, -0.4),// Title 3
    titleLarge     = sg(17, 22, FontWeight.SemiBold, -0.3),// Headline
    bodyLarge      = sg(17, 22, FontWeight.Normal, -0.2),  // Body
    bodyMedium     = sg(16, 21, FontWeight.Normal, -0.31), // Callout
    titleMedium    = sg(15, 20, FontWeight.Normal, -0.23), // Subhead
    bodySmall      = sg(13, 18, FontWeight.Normal, -0.08), // Footnote
    labelMedium    = sg(12, 16, FontWeight.Normal, 0.0),   // Caption 1
    labelSmall     = sg(11, 13, FontWeight.Normal, 0.06),  // Caption 2
)

fun TextStyle.sheetLineHeight(): TextStyle = copy(lineHeight = LiiveType.bodyLarge.lineHeight)

// Inline sheet text inherits --type-body-tracking from TIDE base.css.
private val LiiveInheritedTracking = (-0.43).sp
fun TextStyle.sheetLabel(): TextStyle = sheetLineHeight().copy(letterSpacing = LiiveInheritedTracking)

val LiiveSheetMeta = LiiveType.titleMedium.sheetLabel().copy(fontSize = 14.sp)
val LiiveSheetMetaSemibold = LiiveSheetMeta.copy(fontWeight = FontWeight.SemiBold)
