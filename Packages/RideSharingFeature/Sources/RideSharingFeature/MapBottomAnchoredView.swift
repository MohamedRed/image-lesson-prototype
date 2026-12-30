import SwiftUI

struct MapBottomAnchoredView<Content: View>: View {
    let position: CGPoint
    let content: Content

    init(position: CGPoint, @ViewBuilder content: () -> Content) {
        self.position = position
        self.content = content()
    }

    var body: some View {
        content
            .fixedSize()
            .frame(width: 0, height: 0, alignment: .bottom)
            .position(position)
    }
}
