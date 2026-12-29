import Foundation

/// Turns a stream of sound into steady pitches, ignoring one-off misreadings.
public struct PitchTracker: Sendable {
    private let detector: PitchDetector
    private let hop: Int
    private var samples: [Float] = []
    private var recent: [Double] = []

    public init(sampleRate: Double) {
        detector = PitchDetector(sampleRate: sampleRate)
        hop = detector.windowLength / 4
    }

    /// Adds the next piece of sound, of any length.
    /// - Returns: the pitch now sounding in hertz, or nil if there isn't a steady one.
    public mutating func add(_ newSamples: [Float]) -> Double? {
        samples += newSamples
        while samples.count >= detector.windowLength {
            if let frequency = detector.frequency(in: Array(samples.prefix(detector.windowLength))) {
                recent = recent.suffix(Self.agreeing - 1) + [frequency]
            } else {
                recent = []
            }
            samples.removeFirst(hop)
        }
        return steadyPitch
    }

    private var steadyPitch: Double? {
        let sorted = recent.sorted()
        guard sorted.count == Self.agreeing, 1200 * log2(sorted[sorted.count - 1] / sorted[0]) < 35 else {
            return nil
        }
        return sorted[sorted.count / 2]
    }

    /// How many readings in a row must agree.
    private static let agreeing = 3
}
