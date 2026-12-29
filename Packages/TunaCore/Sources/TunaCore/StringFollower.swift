import Foundation

/// Works out which string is sounding from one pitch after another. Once it knows the string, by
/// hearing it clearly or by being told, it keeps to it while the pitch moves gradually.
public struct StringFollower: Sendable {
    public let tuning: Tuning
    /// The known string, and the last pitch it was heard at.
    private var known: (string: GuitarString, frequency: Double)?

    public init(tuning: Tuning) {
        self.tuning = tuning
    }

    /// The string the next pitch came from, or nil if it's too far from all of them.
    public mutating func match(for frequency: Double) -> StringMatch? {
        let fresh = tuning.match(for: frequency)
        if let known, keeps(to: known.string, from: known.frequency, to: frequency, fresh: fresh) {
            return settle(on: known.string, at: frequency)
        }
        // An unsure or stray pitch doesn't replace the known string, which may well come back.
        guard case .known(let string, _) = fresh else { return fresh }
        return settle(on: string, at: frequency)
    }

    /// Takes the player's word for which string is sounding at a frequency.
    public mutating func choose(_ string: GuitarString, at frequency: Double) -> StringMatch {
        settle(on: string, at: frequency)
    }

    private mutating func settle(on string: GuitarString, at frequency: Double) -> StringMatch {
        known = (string, frequency)
        return .known(string, cents: string.note.cents(to: frequency))
    }

    private func keeps(
        to string: GuitarString, from last: Double, to frequency: Double, fresh: StringMatch?
    ) -> Bool {
        if abs(1200 * log2(frequency / last)) <= Self.gradualStep { return true }
        // The peg may have been turned while the string was quiet. If the pitch could still be this
        // string and is closer to its note, on the same side, the player is following the guidance.
        // Any other jump could be a different string, so it's safer to ask.
        guard case .unsure(let lower, let higher) = fresh, string == lower || string == higher else {
            return false
        }
        let before = string.note.cents(to: last)
        let now = string.note.cents(to: frequency)
        return before * now > 0 && abs(now) < abs(before)
    }

    /// How far a turning string can move between readings, in cents. Readings come about ten times
    /// a second, so this allows for turning a peg quickly.
    private static let gradualStep = 50.0
}
