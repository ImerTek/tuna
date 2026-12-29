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

    @Test func tellsTheTwoEStringsApart() {
        #expect(Tuning.standard.match(for: 82.41)?.string.number == 6)
        #expect(Tuning.standard.match(for: 329.63)?.string.number == 1)
    }

    @Test func recognizesAFlatString() throws {
        // A semitone below A.
        let match = try #require(Tuning.standard.match(for: Note(midi: 44).frequency))
        #expect(match.string.number == 5)
        #expect(abs(match.cents + 100) < 0.001)
        #expect(match.isSure)
    }

    @Test func isUnsureBetweenTwoStrings() throws {
        // G sharpened by two semitones is also B flattened by two.
        let match = try #require(Tuning.standard.match(for: Note(midi: 57).frequency))
        #expect(!match.isSure)
    }

    @Test func ignoresSoundsFarFromEveryString() {
        #expect(Tuning.standard.match(for: 55) == nil)
        #expect(Tuning.standard.match(for: 480) == nil)
    }

    @Test func matchesAgainstTheChosenTuning() {
        let dropD = Tuning(name: "Drop D", midiNotes: [38, 45, 50, 55, 59, 64])
        #expect(dropD.match(for: 73.42)?.string.number == 6)
        #expect(abs(dropD.match(for: 73.42)?.cents ?? 99) < 1)
    }
}
