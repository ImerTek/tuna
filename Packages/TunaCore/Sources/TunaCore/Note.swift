import Foundation

/// A note in equal temperament, with A4 at 440 Hz.
public struct Note: Hashable, Sendable {
    /// The MIDI note number: 69 is A4, 40 is a guitar's low E.
    public let midi: Int

    public init(midi: Int) {
        self.midi = midi
    }

    /// The note closest to a frequency, which must be above zero.
    public init(nearestTo frequency: Double) {
        midi = Int((69 + 12 * log2(frequency / 440)).rounded())
    }

    public var frequency: Double {
        440 * pow(2, Double(midi - 69) / 12)
    }

    /// The note's letter, such as "E" or "D♯".
    public var name: String {
        Self.names[((midi % 12) + 12) % 12]
    }

    /// The note's octave in scientific pitch notation.
    public var octave: Int {
        Int((Double(midi) / 12).rounded(.down)) - 1
    }

    /// How far a frequency is from this note, in hundredths of a semitone. Negative is flat.
    public func cents(to frequency: Double) -> Double {
        1200 * log2(frequency / self.frequency)
    }

    private static let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
}
