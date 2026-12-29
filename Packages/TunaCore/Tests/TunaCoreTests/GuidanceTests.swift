import Testing
@testable import TunaCore

struct GuidanceTests {
    private let a = Tuning.standard.strings[1]
    private let d = Tuning.standard.strings[2]

    /// Hears a string at each distance in turn, a tenth of a second apart, and gives the words
    /// after each.
    private func words(
        _ cents: [Double], string: GuitarString? = nil, from start: Double = 0, in guide: inout StringGuide
    ) -> [String] {
        cents.enumerated().map { index, cents in
            guide.hear(.known(string ?? a, cents: cents), at: start + Double(index) / 10)
            return guide.guidance.words
        }
    }

    private func guideInTune() -> StringGuide {
        var guide = StringGuide()
        guide.hear(.known(a, cents: 0), at: 0)
        guide.hear(.known(a, cents: 0), at: 0.5)
        #expect(guide.guidance.words == "In tune")
        return guide
    }

    // MARK: Instructions

    @Test(arguments: [
        (-300.0, "Tighten a lot"), (-101, "Tighten a lot"), (-99, "Tighten"), (-21, "Tighten"),
        (-19, "Tighten a little"), (-4.1, "Tighten a little"), (-3.9, "Almost there"), (0, "Almost there"),
        (3.9, "Almost there"), (4.1, "Loosen a little"), (19, "Loosen a little"), (21, "Loosen"),
        (99, "Loosen"), (101, "Loosen a lot"), (300, "Loosen a lot")
    ])
    func theFirstReadingGoesByTheBoundariesAlone(cents: Double, expected: String) {
        var guide = StringGuide()
        #expect(words([cents], in: &guide) == [expected])
    }

    /// Each boundary, crossed outward then back inward: the words change only once clearly past it.
    @Test(arguments: [
        (4.0, 1.0, "Almost there", "a little"), (20, 3, "a little", ""), (100, 10, "", "a lot")
    ])
    func changesOnlyWhenClearlyPastABoundary(boundary: Double, slack: Double, near: String, far: String) {
        for (sign, verb) in [(-1.0, "Tighten"), (1, "Loosen")] {
            func phrase(_ ending: String) -> String {
                ending == "Almost there" ? ending : ending.isEmpty ? verb : "\(verb) \(ending)"
            }
            var guide = StringGuide()
            let distances = [
                boundary - slack - 0.1, boundary + slack - 0.1, boundary + slack + 0.1,
                boundary - slack + 0.1, boundary - slack - 0.1
            ]
            #expect(
                words(distances.map { sign * $0 }, in: &guide)
                    == [phrase(near), phrase(near), phrase(far), phrase(far), phrase(near)]
            )
        }
    }

    @Test(arguments: [-100.0, -20, -4, 4, 20, 100])
    func neverFlickersAtABoundary(boundary: Double) {
        for first in [-0.9, 0.9] {
            var guide = StringGuide()
            let wavering = (0..<50).map { boundary + ($0.isMultiple(of: 2) ? first : -first) }
            #expect(Set(words(wavering, in: &guide)).count == 1)
        }
    }

    @Test func goesThroughEveryInstructionInOrder() {
        let all = [
            "Tighten a lot", "Tighten", "Tighten a little", "Almost there",
            "Loosen a little", "Loosen", "Loosen a lot"
        ]
        for (direction, expected) in [(1.0, all), (-1, all.reversed())] {
            var guide = StringGuide()
            let turn = stride(from: -150.0, through: 150, by: 2).map { direction * $0 }
            let heard = words(turn, in: &guide)
            let changes = heard.enumerated().filter { $0.offset == 0 || heard[$0.offset - 1] != $0.element }
            #expect(changes.map(\.element) == expected)
        }
    }

    @Test func skipsStraightToTheRightInstructionOnAJump() {
        var guide = StringGuide()
        #expect(words([-150, 50, -10, 0], in: &guide) == ["Tighten a lot", "Loosen", "Tighten a little", "Almost there"])
    }

    // MARK: In tune

    @Test func isInTuneAfterHalfASecond() {
        for cents in [-3.0, 0, 3] {
            var guide = StringGuide()
            for (time, expected) in [(10.0, "Almost there"), (10.49, "Almost there"), (10.5, "In tune")] {
                guide.hear(.known(a, cents: cents), at: time)
                #expect(guide.guidance.words == expected, "\(cents) cents at \(time)")
            }
        }
    }

    @Test func isNeverInTuneFurtherThanThreeCentsOff() {
        for cents in [-3.1, 3.1] {
            var guide = StringGuide()
            #expect(Set(words(Array(repeating: cents, count: 50), in: &guide)) == ["Almost there"])
        }
    }

    @Test func passingThroughTheNoteDoesNotCount() {
        for direction in [-1.0, 1] {
            var guide = StringGuide()
            let turn = stride(from: -30.0, through: 30, by: 1.5).map { direction * $0 }
            #expect(!words(turn, in: &guide).contains("In tune"))
        }
    }

    @Test func leavingBeforeHalfASecondStartsTheWaitAgain() {
        var guide = StringGuide()
        for (time, cents) in [(0.0, 0.0), (0.4, 0), (0.45, 3.5), (0.5, 0), (0.99, 0)] {
            guide.hear(.known(a, cents: cents), at: time)
            #expect(guide.guidance.words == "Almost there", "at \(time)")
        }
        guide.hear(.known(a, cents: 0), at: 1)
        #expect(guide.guidance.words == "In tune")
    }

    @Test func staysInTuneUntilMoreThanSixCentsOff() {
        for (sign, expected) in [(-1.0, "Tighten a little"), (1, "Loosen a little")] {
            var guide = guideInTune()
            #expect(words([4, 5.9, 0, 6, 6.1, 5].map { sign * $0 }, from: 1, in: &guide)
                == ["In tune", "In tune", "In tune", "In tune", expected, expected])
        }
    }

    @Test func mustHoldAgainAfterLeavingInTune() {
        var guide = guideInTune()
        #expect(words([10, 0, 0], from: 1, in: &guide) == ["Loosen a little", "Almost there", "Almost there"])
        guide.hear(.known(a, cents: 0), at: 1.7)
        #expect(guide.guidance.words == "In tune")
    }

    // MARK: Changing strings

    @Test func aNewStringStartsAfresh() {
        var guide = guideInTune()
        #expect(words([0], string: d, from: 0.6, in: &guide) == ["Almost there"])
        #expect(guide.guidance.message == .tune(d, .almostThere))
        guide.hear(.known(d, cents: 0), at: 1.2)
        #expect(guide.guidance.words == "In tune")
        // Going back, A has to earn it again too.
        #expect(words([0], from: 1.3, in: &guide) == ["Almost there"])
    }

    @Test func aNewStringIgnoresTheLastOnesSlack() {
        var guide = StringGuide()
        // 21 cents isn't clearly past 20 for A, but it's all there is to go on for D.
        #expect(words([10, 21], in: &guide) == ["Loosen a little", "Loosen a little"])
        #expect(words([21], string: d, from: 1, in: &guide) == ["Loosen"])
    }

    @Test func halfASecondIsNotSharedBetweenStrings() {
        var guide = StringGuide()
        _ = words([0, 0, 0, 0], in: &guide)
        #expect(words([0, 0, 0], string: d, from: 0.4, in: &guide).last == "Almost there")
    }

    // MARK: Nothing heard, unsure and faded

    @Test func asksForAPluckUntilAStringIsHeard() {
        var guide = StringGuide()
        #expect(guide.guidance == Guidance(.pluck))
        #expect(guide.guidance.words == "Pluck a string")
        guide.fade()
        guide.hear(nil, at: 0)
        #expect(guide.guidance == Guidance(.pluck))
    }

    @Test func offersBothStringsWhenUnsure() {
        var guide = StringGuide()
        guide.hear(.unsure(a, d), at: 0)
        #expect(guide.guidance == Guidance(.ask(a, d)))
        #expect(guide.guidance.words == "Which string is this?")
        guide.fade()
        #expect(guide.guidance == Guidance(.ask(a, d), isFaded: true))
        guide.hear(.known(a, cents: 250), at: 1)
        #expect(guide.guidance == Guidance(.tune(a, .loosenALot)))
    }

    @Test func keepsTheLastWordsWhenAStringFades() {
        var guide = StringGuide()
        guide.hear(.known(a, cents: -50), at: 0)
        #expect(guide.guidance == Guidance(.tune(a, .tighten)))
        guide.fade()
        #expect(guide.guidance == Guidance(.tune(a, .tighten), isFaded: true))
        guide.hear(.known(a, cents: -10), at: 5)
        #expect(guide.guidance == Guidance(.tune(a, .tightenALittle)))
    }

    @Test func aStraySoundKeepsTheLastWords() {
        var guide = guideInTune()
        guide.hear(nil, at: 0.6)
        #expect(guide.guidance == Guidance(.tune(a, .inTune), isFaded: true))
    }

    @Test func staysInTuneThroughAnotherPluckOfTheSameString() {
        var guide = guideInTune()
        guide.fade()
        #expect(words([5], from: 10, in: &guide) == ["In tune"])
    }

    @Test func silenceDoesNotCountTowardsInTune() {
        var guide = StringGuide()
        guide.hear(.known(a, cents: 0), at: 0)
        guide.fade()
        #expect(words([0], from: 10, in: &guide) == ["Almost there"])
    }
}
