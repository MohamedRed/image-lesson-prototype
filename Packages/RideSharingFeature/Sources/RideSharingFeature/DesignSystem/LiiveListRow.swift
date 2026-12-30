import SwiftUI

public struct LiiveListRow<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String?
    var value: String?
    var divider: Bool
    var chevron: Bool
    let leading: Leading
    let trailing: Trailing
    let action: (() -> Void)?

    public init(
        title: String,
        subtitle: String? = nil,
        value: String? = nil,
        divider: Bool = true,
        chevron: Bool = false,
        action: (() -> Void)? = nil,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.value = value
        self.divider = divider
        self.chevron = chevron
        self.action = action
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        if let action {
            Button(action: action) { row }
                .buttonStyle(LiiveListRowButtonStyle())
                .accessibilityLabel(Text(title))
                .accessibilityValue(Text([subtitle, value].compactMap { $0 }.joined(separator: ", ")))
        } else {
            row
        }
    }

    private var row: some View {
        VStack(spacing: 0) {
            HStack(spacing: LiiveListRowLayout.rowSpacing) {
                leading
                VStack(alignment: .leading, spacing: LiiveListRowLayout.textSpacing) {
                    Text(title)
                        .font(LiiveFont.body)
                        .tracking(LiiveFont.Tracking.title3)
                        .foregroundColor(LiiveColor.text)
                        .lineLimit(1)
                        .frame(minHeight: LiiveLineHeight.body)
                    if let subtitle {
                        Text(subtitle)
                            .font(LiiveFont.footnote)
                            .tracking(LiiveFont.Tracking.inherited)
                            .foregroundColor(LiiveColor.textSecondary)
                            .lineLimit(2)
                            .frame(minHeight: LiiveLineHeight.body)
                    }
                }
                Spacer(minLength: 0)
                if let value {
                    Text(value)
                        .font(LiiveFont.body)
                        .foregroundColor(LiiveColor.textSecondary)
                }
                trailing
                if chevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: LiiveListRowLayout.chevronIconSize, weight: .semibold))
                        .foregroundColor(LiiveColor.textTertiary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, LiiveListRowLayout.horizontalPadding)
            .padding(.vertical, LiiveListRowLayout.verticalPadding)
            .frame(minHeight: LiiveSpacing.touchMin)
            if divider {
                Rectangle()
                    .fill(LiiveColor.separator)
                    .frame(height: LiiveListRowLayout.dividerHeight)
            }
        }
        .contentShape(Rectangle())
    }
}

private struct LiiveListRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? LiiveColor.fillQuaternary : Color.clear)
            .animation(.easeOut(duration: LiiveMotion.fast), value: configuration.isPressed)
    }
}

private enum LiiveListRowLayout {
    static let rowSpacing = LiiveSpacing.m
    static let textSpacing = LiiveSpacing.xs2 / 2
    static let chevronIconSize = LiiveSpacing.l - LiiveSpacing.xs2
    static let horizontalPadding = LiiveSpacing.screenGutter
    static let verticalPadding = LiiveSpacing.s + LiiveSpacing.xs2
    static let dividerHeight = LiiveSpacing.xs2 / 4
}
