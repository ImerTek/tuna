import Foundation

/// Finds the pitch of a short stretch of sound, using the YIN method: the pitch is the shortest
/// delay at which the sound lines up with itself. That works even when a phone's microphone barely
/// hears a low string's fundamental.
///
/// The search runs on a thinned-out copy of the sound to keep it cheap, then the answer is refined
/// at the full sample rate.
public struct PitchDetector: Sendable {
    /// The pitches searched for, which leaves room for low tunings and badly sharp strings.
    public static let range = 50.0...500.0

    public let sampleRate: Double
    /// How many samples `frequency(in:)` needs.
    public let windowLength: Int

    private let step: Int
    private let shortestLag: Int
    private let longestLag: Int

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        step = max(1, Int(sampleRate / 12_000))
        let coarseRate = sampleRate / Double(step)
        shortestLag = Int(coarseRate / Self.range.upperBound)
        longestLag = Int((coarseRate / Self.range.lowerBound).rounded(.up))
        windowLength = Int(sampleRate * 0.085)
    }

    /// The pitch in hertz, or nil for silence, noise or anything else without a clear pitch.
    public func frequency(in samples: [Float]) -> Double? {
        guard samples.count >= windowLength else { return nil }
        let mean = samples.reduce(0, +) / Float(samples.count)
        let centred = samples.map { $0 - mean }
        let power = centred.reduce(0) { $0 + $1 * $1 } / Float(centred.count)
        guard power.squareRoot() > Self.quietest else { return nil }

        guard let coarse = coarseLag(in: thinned(centred)) else { return nil }
        let frequency = sampleRate / refinedLag(near: coarse * step, in: centred)
        return Self.range.contains(frequency) ? frequency : nil
    }

    /// Averages each run of `step` samples into one.
    private func thinned(_ samples: [Float]) -> [Float] {
        guard step > 1 else { return samples }
        return stride(from: 0, through: samples.count - step, by: step).map { start in
            samples[start..<start + step].reduce(0, +) / Float(step)
        }
    }

    private func coarseLag(in samples: [Float]) -> Int? {
        let last = longestLag + 1
        let count = samples.count - last
        // YIN's normalised difference: near 0 where the sound repeats, around 1 where it doesn't.
        var normalised = [Float](repeating: 1, count: last + 1)
        var total: Float = 0
        for lag in 1...last {
            let difference = Self.difference(samples, lag: lag, count: count)
            total += difference
            normalised[lag] = total > 0 ? difference * Float(lag) / total : 1
        }

        let lags = shortestLag...longestLag
        guard let best = lags.map({ normalised[$0] }).min(), best < Self.clearest else { return nil }
        // Multiples of the period line up too, so take the first dip about as deep as the deepest.
        // Allowing much more slack would accept half the period when the even harmonics are loud.
        let limit = min(Self.clearest, best + 0.05)
        guard var lag = lags.first(where: { normalised[$0] <= limit }) else { return nil }
        while lag < longestLag, normalised[lag + 1] < normalised[lag] { lag += 1 }
        return lag
    }

    /// The exact lag close to a coarse one, to a fraction of a sample.
    private func refinedLag(near coarse: Int, in samples: [Float]) -> Double {
        let first = max(1, coarse - step - 1)
        let last = coarse + step + 1
        let count = samples.count - last
        let differences = (first...last).map { Double(Self.difference(samples, lag: $0, count: count)) }
        guard let lowest = differences.indices.min(by: { differences[$0] < differences[$1] }) else {
            return Double(coarse)
        }
        let lag = Double(first + lowest)
        guard lowest > 0, lowest < differences.count - 1 else { return lag }
        // The bottom of the parabola through the lowest point and its neighbours.
        let (before, at, after) = (differences[lowest - 1], differences[lowest], differences[lowest + 1])
        let curve = before - 2 * at + after
        return curve > 0 ? lag + (before - after) / (2 * curve) : lag
    }

    private static func difference(_ samples: [Float], lag: Int, count: Int) -> Float {
        samples.withUnsafeBufferPointer { samples in
            var sum: Float = 0
            var index = 0
            while index < count {
                let delta = samples[index] - samples[index + lag]
                sum += delta * delta
                index += 1
            }
            return sum
        }
    }

    /// Kept very low so an unplugged electric guitar still registers.
    private static let quietest: Float = 0.0003
    /// How closely the sound must repeat to count as a pitch; lower is stricter.
    private static let clearest: Float = 0.15
}
