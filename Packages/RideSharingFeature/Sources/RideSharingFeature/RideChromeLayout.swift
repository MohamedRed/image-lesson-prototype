import SwiftUI

enum RideChromeLayout {
    static let topInset = LiiveSpacing.safeTop + LiiveSpacing.m + LiiveSpacing.xs2
    static let horizontalPadding = LiiveSpacing.screenGutter
    static let glassPanelPadding = LiiveSpacing.xs2 - LiiveSpacing.xs2
    static let badgeHorizontalPadding = LiiveSpacing.m
    static let badgeVerticalPadding = LiiveSpacing.s - LiiveSpacing.xs2 / 2
    static let placeholderSize = LiiveSpacing.xs2 / 2
    static let buttonSpacing = LiiveSpacing.s
    static let buttonSize = LiiveControl.md
    static let buttonIconSize = LiiveSpacing.xl - LiiveSpacing.xs2 / 2
    static let buttonIconWeight = Font.Weight.semibold
    static func sosTopInset(extraTop: CGFloat) -> CGFloat {
        let gap = max(LiiveSpacing.s, LiiveSpacing.m + LiiveSpacing.xs2 - extraTop)
        return topInset + buttonSize + gap
    }
    static let sosTrailingPadding = LiiveSpacing.screenGutter
    static let sosSize = LiiveControl.xl - LiiveSpacing.xs2
    static let noticeTopInset = topInset + buttonSize + LiiveSpacing.l
    static let noticeMaxWidth = 340.0
    static let noticeTextGap = LiiveSpacing.xs
    static let noticePanelPadding = EdgeInsets(
        top: LiiveSpacing.m,
        leading: LiiveSpacing.l,
        bottom: LiiveSpacing.m,
        trailing: LiiveSpacing.l
    )
}
