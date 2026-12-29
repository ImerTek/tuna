import SwiftUI
import TunaCore

/// The pool of water, which sinks, rises or lies flat to follow the string. Decorative: the words
/// always say the same thing.
struct PoolView: View {
    let guidance: Guidance
    let cents: Double?
    /// How far above the water's surface it's seen from, in degrees.
    let viewingAngle: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var water = Water()

    var body: some View {
        // Nothing is drawn while the water is still, to save the battery.
        TimelineView(.animation(minimumInterval: 1 / 60, paused: water.isStill(reduceMotion: reduceMotion))) { timeline in
            Rectangle()
                .fill(Color.poolBackground)
                .colorEffect(shader)
                .onChange(of: timeline.date) { last, now in
                    // The first frame after a rest would otherwise jump ahead.
                    let seconds = min(max(now.timeIntervalSince(last), 0), 0.05)
                    water.advance(by: seconds, reduceMotion: reduceMotion)
                }
        }
        .onChange(of: Reading(guidance: guidance, cents: cents), initial: true) { _, reading in
            water.follow(reading.guidance, cents: reading.cents)
        }
        .accessibilityHidden(true)
    }

    private var shader: Shader {
        ShaderLibrary.pool(
            .boundingRect,
            .float(viewingAngle * .pi / 180),
            .float(water.look.height),
            .float(water.spin),
            .float(water.look.chop),
            .float(water.chopTime),
            .float(water.rippleRadius),
            .float(water.rippleStrength),
            .float(water.look.life),
            .float(water.look.rim)
        )
    }

    private struct Reading: Equatable {
        let guidance: Guidance
        let cents: Double?
    }
}

extension Color {
    /// Behind the pool and the rest of the screen.
    static let poolBackground = Color(red: 0.0157, green: 0.0784, blue: 0.1216)
}
