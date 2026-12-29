import Foundation
import Testing
@testable import TunaCore

struct TuningTests {
    @Test func namesNotes() {
        #expect(Note(midi: 40).name == "E")
        #expect(Note(midi: 40).octave == 2)
        #expect(Note(midi: 51).name == "D♯")
        #expect(Note(midi: 69).frequency == 440)
        #expect(Note(nearestTo: 82) == Note(midi: 40))
    }

    @Test func numbersStandardStringsFromThickToThin() {
        #expect(Tuning.standard.strings.map(\.number) == [6, 5, 4, 3, 2, 1])
        #expect(Tuning.standard.strings.map(\.note.name) == ["E", "A", "D", "G", "B", "E"])
    }

    @Test func givesStringsThatShareALetterDifferentNames() {
        #expect(Tuning.standard.strings.map(\.name) == ["Low E", "A", "D", "G", "B", "High E"])
        let dadgad = Tuning(name: "DADGAD", midiNotes: [38, 45, 50, 55, 57, 62])
        #expect(dadgad.strings.map(\.name) == ["Low D", "Low A", "Middle D", "G", "High A", "High D"])
    }

    @Test func tellsTheTwoEStringsApart() {
        #expect(Tuning.standard.match(for: 82.41)?.string?.name == "Low E")
        #expect(Tuning.standard.match(for: 329.63)?.string?.name == "High E")
    }

    @Test func recognizesAFlatString() throws {
        // A semitone below A.
        let match = try #require(Tuning.standard.match(for: Note(midi: 44).frequency))
        guard case .known(let string, let cents) = match else {
            Issue.record("Unsure of a string a semitone flat")
            return
        }
        #expect(string.name == "A")
        #expect(abs(cents + 100) < 0.001)
    }

    @Test func offersBothStringsWhenUnsureThickestFirst() {
        // G sharpened by two semitones is also B flattened by two.
        let strings = Tuning.standard.strings
        for cents in [-20.0, 0, 20] {
            let frequency = Note(midi: 57).frequency * pow(2, cents / 1200)
            #expect(Tuning.standard.match(for: frequency) == .unsure(strings[3], strings[4]))
        }
    }

    @Test func ignoresSoundsFarFromEveryString() {
        #expect(Tuning.standard.match(for: 55) == nil)
        #expect(Tuning.standard.match(for: 480) == nil)
    }

    @Test func matchesAgainstTheChosenTuning() {
        let dropD = Tuning(name: "Drop D", midiNotes: [38, 45, 50, 55, 59, 64])
        #expect(dropD.match(for: 73.42)?.string?.number == 6)
    }
}
