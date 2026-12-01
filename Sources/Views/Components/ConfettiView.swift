import SwiftUI

/// One falling confetti piece. Random parameters are rolled when a burst
/// starts, so every celebration looks slightly different.
private struct NuConfettiPiece: Identifiable {
    let id: Int
    let xFraction: Double
    let delay: Double
    let duration: Double
    let size: CGFloat
    let cornerRadius: CGFloat
    let spinDegrees: Double
    let drift: CGFloat
    let color: Color
}

/// Lightweight one-shot confetti overlay in muted galaxy tones (purple,
/// teal, amber). Show it in a ZStack and bump `trigger` whenever a
/// celebration should fire; ~60 pieces fall once with rotation, then the
/// overlay hides itself after ~2.8 seconds. It never intercepts touches.
public struct ConfettiView: View {
    public let trigger: Int

    @State private var pieces: [NuConfettiPiece] = []
    @State private var isFalling: Bool = false
    @State private var isVisible: Bool = false

    private static let palette: [Color] = [
        Color(red: 0.545, green: 0.498, blue: 0.722), // muted purple
        Color(red: 0.718, green: 0.651, blue: 0.851), // soft lavender
        Color(red: 0.435, green: 0.659, blue: 0.627), // muted teal
        Color(red: 0.851, green: 0.702, blue: 0.435), // muted amber
        Color(red: 0.604, green: 0.561, blue: 0.659)  // gray-purple
    ]

    public init(trigger: Int) {
        self.trigger = trigger
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                if isVisible {
                    ForEach(pieces) { piece in
                        RoundedRectangle(cornerRadius: piece.cornerRadius)
                            .fill(piece.color)
                            .frame(width: piece.size, height: piece.size * 0.62)
                            .rotationEffect(.degrees(isFalling ? piece.spinDegrees : 0))
                            .position(
                                x: piece.xFraction * geo.size.width + (isFalling ? piece.drift : 0),
                                y: isFalling ? geo.size.height + 50 : -50
                            )
                            .animation(
                                .linear(duration: piece.duration).delay(piece.delay),
                                value: isFalling
                            )
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { newValue in
            if newValue > 0 {
                launch(triggerValue: newValue)
            }
        }
    }

    private func launch(triggerValue: Int) {
        pieces = (0..<60).map { index in
            NuConfettiPiece(
                id: index,
                xFraction: Double.random(in: 0.02...0.98),
                delay: Double.random(in: 0...0.35),
                duration: Double.random(in: 1.9...2.6),
                size: CGFloat.random(in: 6...11),
                cornerRadius: CGFloat.random(in: 1...3),
                spinDegrees: Double.random(in: 240...720) * (index % 2 == 0 ? 1 : -1),
                drift: CGFloat.random(in: -36...36),
                color: Self.palette[index % Self.palette.count]
            )
        }
        isVisible = true
        isFalling = false
        // Flip on the next runloop tick so the animation actually runs.
        DispatchQueue.main.async {
            isFalling = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.9) {
            // Only hide if no newer burst has started in the meantime.
            if trigger == triggerValue {
                isVisible = false
                isFalling = false
                pieces = []
            }
        }
    }
}
