import Foundation

public enum RidePreviewStates {
    public static let flow: [(name: String, state: RideUIState)] = [
        ("01-destination", RideUIState()),
        ("02-options-pool", pool(.options)),
        ("03-matching", pool(.matching)),
        ("04-enroute-compact", pool(.enroute, progress: 0.32)),
        ("05-enroute-expanded", pool(.enroute, progress: 0.75)),
        ("06-payment", pool(.complete, progress: 1)),
        ("07-receipt", receipt),
        ("08-sos-confirmation", sos)
    ]

    private static var receipt: RideUIState {
        var state = pool(.complete, progress: 1)
        state.paid = true
        return state
    }

    private static var sos: RideUIState {
        var state = pool(.enroute, progress: 0.18)
        state.isSOSPresented = true
        return state
    }

    private static func pool(_ phase: RidePhase, progress: Double = 0) -> RideUIState {
        var state = RideUIState()
        let destination = RideFixtures.unionSquare
        state.phase = phase
        state.carProgress = progress
        state.destination = destination
        state.config = RideConfiguration(tier: .pool, destinationName: destination.title)
        state.tripSummary = RideTripSummary(configuration: state.config)
        state.driver = RideFixtures.driver
        return state
    }
}
