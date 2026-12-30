//  LiiveDriverCard.swift  ·  Liive Ride DS (SwiftUI)
//  Matched-driver summary: avatar, name, rating, vehicle + plate, ETA pill.
//  Composes LiiveAvatar + LiiveRatingStars.

import SwiftUI

public struct LiiveDriverCard<Trailing: View>: View {
    let name: String
    var rating: Double? = nil
    var vehicle: String? = nil
    var plate: String? = nil
    var eta: String? = nil
    var speaking: Bool = false
    var avatarImage: Image? = nil
    let trailing: Trailing

    public init(name: String, rating: Double? = nil, vehicle: String? = nil, plate: String? = nil,
                eta: String? = nil, speaking: Bool = false, avatarImage: Image? = nil,
                @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.name = name; self.rating = rating; self.vehicle = vehicle; self.plate = plate
        self.eta = eta; self.speaking = speaking; self.avatarImage = avatarImage; self.trailing = trailing()
    }

    private var driverName: some View {
        Text(name)
            .liiveStyle(.headline)
            .foregroundColor(LiiveColor.text)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func ratingStars(_ rating: Double) -> some View {
        LiiveRatingStars(value: rating, size: LiiveDriverCardLayout.ratingStarSize)
            .fixedSize()
    }

    public var body: some View {
        HStack(spacing: 0) {
            LiiveAvatar(name: name, image: avatarImage, size: LiiveDriverCardLayout.avatarSize, ring: speaking)
                .padding(.trailing, LiiveDriverCardLayout.avatarGap)
            VStack(alignment: .leading, spacing: LiiveDriverCardLayout.textSpacing) {
                if let rating {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: LiiveDriverCardLayout.titleRatingSpacing) {
                            driverName.frame(
                                minWidth: LiiveDriverCardLayout.nameWidth,
                                idealWidth: LiiveDriverCardLayout.nameWidth,
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                            ratingStars(rating)
                        }
                        VStack(alignment: .leading, spacing: 0) {
                            driverName
                            ratingStars(rating)
                        }
                    }
                } else {
                    driverName
                }
                if vehicle != nil || plate != nil {
                    HStack(spacing: 0) {
                        if let vehicle {
                            Text(vehicle)
                                .foregroundColor(LiiveColor.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                        if vehicle != nil && plate != nil { Text(" · ").foregroundColor(LiiveColor.textSecondary) }
                        if let plate {
                            Text(plate)
                                .fontWeight(.semibold)
                                .tracking(LiiveDriverCardLayout.plateTracking)
                                .foregroundColor(LiiveColor.text)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .font(LiiveFont.sheetMeta)
                    .tracking(LiiveFont.Tracking.inherited)
                    .lineLimit(1)
                    .frame(minHeight: LiiveLineHeight.body)
                    .padding(.top, LiiveDriverCardLayout.secondaryLineTopPadding)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let eta {
                VStack(alignment: .trailing, spacing: LiiveDriverCardLayout.textSpacing) {
                    Text(eta).font(LiiveFont.title2.monospacedDigit()).foregroundColor(LiiveColor.accent)
                        .fixedSize()
                    Text("away").font(LiiveFont.caption2).foregroundColor(LiiveColor.textSecondary)
                        .frame(minHeight: LiiveLineHeight.body, alignment: .top)
                }
                .padding(.leading, LiiveDriverCardLayout.etaGap)
            }
            trailing.padding(.leading, LiiveDriverCardLayout.actionGap)
        }
        .padding(LiiveDriverCardLayout.cardPadding)
        .background(LiiveColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: LiiveRadius.lg, style: .continuous))
        .liiveShadow(.card)
    }
}

private enum LiiveDriverCardLayout {
    static let avatarGap = LiiveSpacing.l
    static let etaGap = LiiveSpacing.xs + LiiveSpacing.xs2
    static let actionGap = LiiveSpacing.m
    static let nameWidth = LiiveControl.lg
    static let titleRatingSpacing = LiiveSpacing.xs + LiiveSpacing.xs2
    static let textSpacing = LiiveSpacing.xs2
    static let avatarSize = LiiveControl.lg + LiiveSpacing.xs2
    static let ratingStarSize = LiiveSpacing.m + LiiveSpacing.xs2 / 2
    static let secondaryLineTopPadding = LiiveSpacing.xs2
    static let plateTracking = LiiveSpacing.xs2 / 4
    static let cardPadding = LiiveSpacing.m + LiiveSpacing.xs2
}
