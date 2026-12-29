import Foundation

/// One of the guitar's strings and the note it should sound.
public struct GuitarString: Hashable, Sendable {
    /// The string's number as guitarists count it: 6 is the thickest, 1 the thinnest.
    public let number: Int
    public let note: Note

    public init(number: Int, note: Note) {
        self.number = number
        self.note = note
    }
}

/// The notes a guitar's strings are meant to sound.
public struct Tuning: Hashable, Sendable {
    public let name: String
    /// From the thickest string to the thinnest.
    public let strings: [GuitarString]

    /// - Parameter midiNotes: one MIDI note per string, thickest string first.
    public init(name: String, midiNotes: [Int]) {
        self.name = name
        strings = midiNotes.enumerated().map { index, midi in
            GuitarString(number: midiNotes.count - index, note: Note(midi: midi))
        }
    }

    /// E A D G B E, the tuning the app always opens in.
    public static let standard = Tuning(name: "Standard", midiNotes: [40, 45, 50, 55, 59, 64])

    /// The string a frequency most likely came from, or nil if it's too far from all of them.
    public func match(for frequency: Double) -> StringMatch? {
        let ranked = strings
            .map { (string: $0, cents: $0.note.cents(to: frequency)) }
            .sorted { abs($0.cents) < abs($1.cents) }
        guard let best = ranked.first, abs(best.cents) <= Self.farthestMatch else { return nil }
        let isSure = ranked.dropFirst().first.map { abs($0.cents) >= 2 * abs(best.cents) } ?? true
        return StringMatch(string: best.string, cents: best.cents, isSure: isSure)
    }

    /// Five semitones, in cents. Beyond that the sound probably isn't one of these strings.
    private static let farthestMatch = 500.0
}

/// The string a sound is thought to have come from.
public struct StringMatch: Hashable, Sendable {
    public let string: GuitarString
    /// How far the sound is from the string's note, in cents. Negative is flat.
    public let cents: Double
    /// False when the next closest string is nearly as likely.
    public let isSure: Bool
}
