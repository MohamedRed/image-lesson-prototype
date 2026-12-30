import SwiftUI

public struct RideSharingView: View {
    @StateObject private var viewModel: RideSharingViewModel
    private let preferredColorScheme: ColorScheme?

    public init(
        service: RideSharingServicing,
        preferredColorScheme: ColorScheme? = .dark,
        initialState: RideUIState? = nil
    ) {
        LiiveFontRegistrar.registerBundledFonts()
        self.preferredColorScheme = preferredColorScheme
        _viewModel = StateObject(wrappedValue: RideSharingViewModel(service: service, initialState: initialState))
    }

    public var body: some View {
        GeometryReader { proxy in
            let extraTop = max(0, proxy.safeAreaInsets.top - RideChromeLayout.topInset)
            let extraBottom = max(0, proxy.safeAreaInsets.bottom - LiiveSpacing.safeBottom)
            rideContent(extraTop: extraTop, extraBottom: extraBottom)
                .ignoresSafeArea(.container, edges: .vertical)
        }
    }

    private func rideContent(extraTop: CGFloat, extraBottom: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            RideMapCanvasView(
                phase: viewModel.state.phase,
                isMultiLeg: viewModel.state.config.isMultiLeg,
                carProgress: viewModel.state.carProgress,
                destinationName: viewModel.state.config.destinationName,
                tripSummary: viewModel.state.tripSummary
            )
            .ignoresSafeArea()
            .accessibilityIdentifier(RideAccessibilityIdentifier.map)

            if viewModel.state.phase == .complete {
                LiiveColor.scrimSubtle
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            VStack {
                RideChromeView(
                    state: viewModel.state,
                    onLocate: { viewModel.handle(.locate) },
                    onToggleMic: { viewModel.handle(.toggleMic) }
                )
                Spacer()
            }

            if let notice = viewModel.state.actionNotice {
                VStack {
                    RideActionNoticeBanner(notice: notice) {
                        viewModel.handle(.dismissActionNotice)
                    }
                    .padding(.top, RideChromeLayout.noticeTopInset)
                    .padding(.horizontal, RideChromeLayout.horizontalPadding)
                    Spacer()
                }
                .transition(.opacity)
            }

            if viewModel.state.phase == .matching || viewModel.state.phase == .enroute {
                VStack {
                    HStack {
                        Spacer()
                        LiiveSOSButton(size: RideChromeLayout.sosSize) {
                            viewModel.handle(.presentSOS(true))
                        }
                        .padding(.trailing, RideChromeLayout.sosTrailingPadding)
                        .padding(.top, RideChromeLayout.sosTopInset(extraTop: extraTop))
                        .accessibilityIdentifier(RideAccessibilityIdentifier.sosButton)
                    }
                    Spacer()
                }
            }

            bottomSheet
        }
        .padding(.top, extraTop)
        .padding(.bottom, extraBottom)
        .allowsHitTesting(!viewModel.state.isSOSPresented)
        .accessibilityHidden(viewModel.state.isSOSPresented)
        .overlay {
            if viewModel.state.isSOSPresented {
                RideSOSConfirmationView(
                    onEmergency: { viewModel.handle(.presentSOS(false)) },
                    onCancel: { viewModel.handle(.presentSOS(false)) }
                )
                .accessibilityAddTraits(.isModal)
                .transition(.opacity)
            }
        }
        .background(LiiveColor.bg)
        .preferredColorScheme(preferredColorScheme)
        .animation(.easeInOut(duration: LiiveMotion.base), value: viewModel.state.phase)
        .accessibilityIdentifier(RideAccessibilityIdentifier.root)
    }

    @ViewBuilder
    private var bottomSheet: some View {
        switch viewModel.state.phase {
        case .destination:
            RideDestinationSheetView(viewModel: viewModel)
        case .options:
            RideOptionsSheetView(viewModel: viewModel)
        case .matching:
            RideMatchingSheetView(viewModel: viewModel)
        case .enroute:
            RideEnrouteSheetView(viewModel: viewModel)
        case .complete:
            RideCompleteSheetView(viewModel: viewModel)
        }
    }
}

private struct RideActionNoticeBanner: View {
    let notice: RideActionNotice
    let onDismiss: () -> Void

    var body: some View {
        Button(action: onDismiss) {
            LiiveGlassPanel(material: .thin, cornerRadius: LiiveRadius.xl, padding: 0) {
                VStack(alignment: .leading, spacing: RideChromeLayout.noticeTextGap) {
                    Text(notice.title)
                        .font(LiiveFont.subhead.weight(.semibold))
                        .foregroundColor(LiiveColor.text)
                    Text(notice.message)
                        .font(LiiveFont.footnote)
                        .foregroundColor(LiiveColor.textSecondary)
                }
                .padding(RideChromeLayout.noticePanelPadding)
                .frame(maxWidth: RideChromeLayout.noticeMaxWidth, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Dismiss ride notice")
    }
}

struct RideSharingView_Previews: PreviewProvider {
    static var previews: some View {
        ForEach([ColorScheme.dark, .light], id: \.self) { scheme in
            ForEach(RidePreviewStates.flow, id: \.name) { screen in
                RideSharingView(
                    service: MockRideSharingService(),
                    preferredColorScheme: scheme,
                    initialState: screen.state
                )
                .previewDisplayName("\(scheme) \(screen.name)")
            }
        }
    }
}
