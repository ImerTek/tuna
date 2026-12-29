import Foundation

/// One of the guitar's strings and the note it should sound.
public struct GuitarString: Hashable, Sendable {
    /// The string's number as guitarists count it: 6 is the thickest, 1 the thinnest.
    public let number: Int
    public let note: Note
    /// What to call the string: its note's letter, with "Low" or "High" if other strings share it.
    public let name: String

    public init(number: Int, note: Note, name: String) {
        self.number = number
        self.note = note
        self.name = name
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
        let notes = midiNotes.map(Note.init(midi:))
        strings = notes.enumerated().map { index, note in
            GuitarString(number: notes.count - index, note: note, name: Self.stringName(at: index, in: notes))
        }
    }

    private static func stringName(at index: Int, in notes: [Note]) -> String {
        let letter = notes[index].name
        let sharing = notes.indices.filter { notes[$0].name == letter }
        guard sharing.count > 1 else { return letter }
        return switch index {
        case sharing.first: "Low \(letter)"
        case sharing.last: "High \(letter)"
        default: "Middle \(letter)"
        }
    }

    /// E A D G B E, the tuning the app always opens in.
    public static let standard = Tuning(name: "Standard", midiNotes: [40, 45, 50, 55, 59, 64])

    /// The string a frequency most likely came from, judged on its own, or nil if it's too far from
    /// all of them. `StringFollower` also takes account of what was heard before.
    public func match(for frequency: Double) -> StringMatch? {
        let ranked = strings
            .map { (string: $0, cents: $0.note.cents(to: frequency)) }
            .sorted { abs($0.cents) < abs($1.cents) }
        guard let best = ranked.first, abs(best.cents) <= Self.farthestMatch else { return nil }
        if let next = ranked.dropFirst().first, abs(next.cents) < 2 * abs(best.cents) {
            // Always thickest first, so the two names don't swap places as the pitch wavers.
            return best.string.number > next.string.number
                ? .unsure(best.string, next.string)
                : .unsure(next.string, best.string)
        }
        return .known(best.string, cents: best.cents)
    }

    /// Five semitones, in cents. Beyond that the sound probably isn't one of these strings.
    private static let farthestMatch = 500.0
}

/// The string a sound is thought to have come from.
public enum StringMatch: Hashable, Sendable {
    /// `cents` is how far the sound is from the string's note. Negative is flat.
    case known(GuitarString, cents: Double)
    /// The two strings it could be, thicker first. There's no distance to report, because the wrong
    /// guess could tell the player to tighten a string that should be loosened.
    case unsure(GuitarString, GuitarString)

    /// The string, or nil when unsure.
    public var string: GuitarString? {
        guard case .known(let string, _) = self else { return nil }
        return string
    }
}
