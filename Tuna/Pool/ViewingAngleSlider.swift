import SwiftUI

/// Tilts the pool to suit where the phone is: on a table, on a knee or propped up.
struct ViewingAngleSlider: View {
    @Binding var angle: Double

    static let start = 42.0
    /// Short of straight down, where a dip and a peak look alike.
    private static let range = 25.0...70.0
    private static let length = 180.0

    var body: some View {
        Slider(value: $angle, in: Self.range) { Text("Viewing angle") }
            .accessibilityValue(Text(Measurement(value: angle.rounded(), unit: UnitAngle.degrees), format: .measurement(width: .wide)))
            .frame(width: Self.length)
            .rotationEffect(.degrees(-90))
            .frame(width: 44, height: Self.length)
    }
}
