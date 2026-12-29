import Foundation
import Testing
@testable import TunaCore

struct StringFollowerTests {
    private let a = Tuning.standard.strings[1]
    private let d = Tuning.standard.strings[2]

    private func frequency(_ cents: Double, from string: GuitarString) -> Double {
        string.note.frequency * pow(2, cents / 1200)
    }

    /// Hears pitches given in cents from A, and names the string after each: nil when it has to ask.
    private func names(_ cents: [Double], in follower: inout StringFollower) -> [String?] {
        cents.map { follower.match(for: frequency($0, from: a))?.string?.name }
    }

    @Test func keepsToEveryStringTurnedThroughTheUnsureZone() {
        for string in Tuning.standard.strings {
            for direction in [-1.0, 1] {
                var follower = StringFollower(tuning: .standard)
                for cents in stride(from: 0.0, through: 450, by: 10) {
                    let match = follower.match(for: frequency(direction * cents, from: string))
                    guard case .known(let heard, let distance) = match else {
                        Issue.record("Lost \(string.name) at \(direction * cents) cents")
                        break
                    }
                    #expect(heard == string)
                    #expect(abs(distance - direction * cents) < 0.001)
                }
            }
        }
    }

    @Test func movesToAnotherStringOnAClearPluck() {
        var follower = StringFollower(tuning: .standard)
        // A, then D a little flat, then G, then back to A.
        #expect(names([0, 460, 1000, 20], in: &follower) == ["A", "D", "G", "A"])
    }

    @Test func movesToAnotherStringFromTheUnsureZone() {
        var follower = StringFollower(tuning: .standard)
        #expect(names([150, 190, 230, 490], in: &follower) == ["A", "A", "A", "D"])
    }

    @Test func asksWhenAPluckJumpsToBetweenTwoStrings() {
        var follower = StringFollower(tuning: .standard)
        #expect(follower.match(for: a.note.frequency)?.string == a)
        // Probably D, badly flat, but it could be A turned a long way while quiet.
        #expect(follower.match(for: frequency(300, from: a)) == .unsure(a, d))
    }

    @Test func offersBothStringsUntilThePlayerChooses() {
        var follower = StringFollower(tuning: .standard)
        for _ in 0..<3 {
            #expect(follower.match(for: frequency(250, from: a)) == .unsure(a, d))
        }
    }

    @Test func keepsToThePlayersChoice() {
        for (choice, turn) in [(a, -20.0), (d, 20)] {
            var follower = StringFollower(tuning: .standard)
            let start = frequency(250, from: a)
            _ = follower.match(for: start)
            #expect(follower.choose(choice, at: start).string == choice)
            for step in 0...12 {
                let heard = follower.match(for: frequency(250 + turn * Double(step), from: a))
                #expect(heard?.string == choice)
            }
        }
    }

    @Test func keepsToAStringBroughtCloserBetweenPlucks() {
        var follower = StringFollower(tuning: .standard)
        _ = follower.choose(a, at: frequency(320, from: a))
        #expect(names([200], in: &follower) == ["A"])
    }

    @Test func leavesThePlayersChoiceOnAClearPluckOfAnotherString() {
        var follower = StringFollower(tuning: .standard)
        _ = follower.choose(a, at: frequency(250, from: a))
        #expect(names([500], in: &follower) == ["D"])
    }

    @Test func remembersTheStringThroughAStraySound() {
        var follower = StringFollower(tuning: .standard)
        // The stray one is far above every string.
        #expect(names([150, 190, 2600, 190], in: &follower) == ["A", "A", nil, "A"])
    }
}
