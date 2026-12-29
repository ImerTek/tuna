#if DEBUG
import Foundation

/// An invented plucked string, for tests and for running the app without a guitar.
public enum SamplePluck {
    /// - Parameter harmonics: the loudness of the fundamental and each harmonic above it.
    public static func samples(
        frequency: Double,
        sampleRate: Double,
        seconds: Double,
        level: Double = 0.1,
        harmonics: [Double] = [0.6, 1, 0.7, 0.4, 0.3, 0.2]
    ) -> [Float] {
        let loudest = harmonics.reduce(0, +)
        return (0..<Int(seconds * sampleRate)).map { index in
            let time = Double(index) / sampleRate
            var value = 0.0
            for (offset, loudness) in harmonics.enumerated() {
                let harmonic = Double(offset + 1)
                value += loudness * exp(-time * harmonic) * sin(2 * .pi * frequency * harmonic * time + harmonic)
            }
            return Float(level * value / loudest)
        }
    }
}
#endif
