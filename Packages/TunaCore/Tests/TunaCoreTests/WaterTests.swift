import Testing
@testable import TunaCore

struct WaterTests {
    private let a = Tuning.standard.strings[1]
    private let d = Tuning.standard.strings[2]

    /// What the water is heading for after one piece of guidance.
    private func target(_ message: Guidance.Message, cents: Double? = nil, isFaded: Bool = false) -> WaterLook {
        var water = Water()
        water.follow(Guidance(message, isFaded: isFaded), cents: cents)
        return water.target
    }

    private func height(_ cents: Double) -> Double {
        target(.tune(a, cents < 0 ? .tighten : .loosen), cents: cents).height
    }

    /// Lets the water move for a while, at 60 frames a second.
    private func run(_ water: inout Water, for seconds: Double, reduceMotion: Bool = false) {
        for _ in 0..<Int((seconds * 60).rounded()) { water.advance(by: 1 / 60, reduceMotion: reduceMotion) }
    }

    // MARK: Which look goes with which guidance

    @Test func nothingHeardIsFlatAndGrey() {
        let look = target(.pluck)
        #expect(look.height == 0 && look.chop == 0 && look.rim == 0)
        #expect(look.life < 0.2)
        #expect(Water().look == look, "The app opens on it, with nothing to settle")
        #expect(Water().isStill(reduceMotion: false))
    }

    @Test func lowSinksAndHighRises() {
        for cents in [1.0, 4, 20, 100, 300, 500] {
            #expect(height(-cents) < 0)
            #expect(height(cents) == -height(-cents))
        }
    }

    @Test func nearTheNoteSmallDifferencesShowMost() {
        let steps = [0.0, 10, 20, 50, 100, 200, 300].map(height)
        let slopes = zip(steps.dropFirst(), steps).map(-)
        #expect(slopes[0] > slopes[1])
        #expect(height(10) - height(5) > height(105) - height(100))
        #expect(abs(height(300) - 1) < 0.001)
    }

    @Test func neverStopsRespondingFarAway() {
        for cents in stride(from: 0.0, to: 1200, by: 10) {
            #expect(height(cents + 10) > height(cents) + 0.002, "\(cents) cents")
        }
    }

    @Test func almostThereIsAVerySlightVortexEvenOnTheNote() {
        for cents in [-3.9, -1, 0, 1, 3.9] {
            let look = target(.tune(a, .almostThere), cents: cents)
            #expect((0.05...0.2).contains(abs(look.height)), "\(cents) cents")
            #expect(look.rim == 0)
        }
    }

    @Test func aStringWaveringOnTheNoteStaysOnItsSide() {
        for side in [-1.0, 1] {
            var water = Water()
            for cents in [3 * side, 0.5, -0.5, 0.9, -0.9] {
                water.follow(Guidance(.tune(a, .almostThere)), cents: cents)
                #expect(water.target.height * side > 0)
            }
            water.follow(Guidance(.tune(a, .almostThere)), cents: -1.5 * side)
            #expect(water.target.height * side < 0)
        }
    }

    @Test func inTuneIsFlatBlueAndLitWhereverItIsInTheRange() {
        for cents in [-5.9, 0, 5.9] {
            #expect(target(.tune(a, .inTune), cents: cents) == WaterLook(height: 0, chop: 0, life: 1, rim: 1))
        }
    }

    @Test func unsureIsChoppyAndNeitherSinksNorRises() {
        let look = target(.ask(a, d), cents: -200)
        #expect(look.chop > 0 && look.height == 0 && look.rim == 0)
        #expect(look.life > target(.pluck).life)
    }

    @Test func fadedKeepsTheShapeAndLosesColour() {
        let messages: [Guidance.Message] = [.tune(a, .tighten), .tune(a, .inTune), .ask(a, d)]
        for message in messages {
            let live = target(message, cents: -50)
            let faded = target(message, cents: -50, isFaded: true)
            #expect(faded.height == live.height && faded.chop == live.chop && faded.rim == live.rim)
            #expect(faded.life < live.life)
        }
    }

    // MARK: Motion

    @Test func changesSmoothlyAndArrives() {
        var water = Water()
        water.follow(Guidance(.tune(a, .tightenALot)), cents: -300)
        var last = 0.0
        for _ in 0..<120 {
            water.advance(by: 1 / 60, reduceMotion: false)
            #expect(water.look.height <= last && last - water.look.height < 0.15)
            last = water.look.height
        }
        #expect(water.look == water.target)
    }

    @Test func theVortexTurnsFasterFurtherAway() {
        func turn(_ cents: Double) -> Double {
            var water = Water()
            water.follow(Guidance(.tune(a, .tighten)), cents: cents)
            run(&water, for: 2)
            let before = water.spin
            water.advance(by: 0.01, reduceMotion: false)
            return (water.spin - before).remainder(dividingBy: 2 * .pi)
        }
        #expect(turn(-200) > turn(-20) && turn(-20) > 0)
        #expect(turn(200) < turn(20) && turn(20) < 0)
    }

    @Test func oneRippleRunsOutwardWhenItComesInTune() {
        var water = Water()
        water.follow(Guidance(.tune(a, .almostThere)), cents: 0)
        #expect(water.rippleStrength == 0)
        water.follow(Guidance(.tune(a, .inTune)), cents: 0)
        #expect(water.rippleStrength == 1)
        run(&water, for: 0.5)
        #expect(water.rippleRadius > 0.3 && water.rippleStrength < 1)

        // More readings, a fade and another pluck don't start a second one.
        run(&water, for: 1.5)
        for isFaded in [false, true, false] {
            water.follow(Guidance(.tune(a, .inTune), isFaded: isFaded), cents: 1)
            #expect(water.rippleStrength == 0)
        }

        water.follow(Guidance(.tune(a, .loosenALittle)), cents: 7)
        water.follow(Guidance(.tune(a, .inTune)), cents: 0)
        #expect(water.rippleStrength == 1)
    }

    @Test func onlyRestsWhenNothingWouldMove() {
        var water = Water()
        for (message, rests) in [
            (Guidance.Message.tune(a, .tighten), false), (.ask(a, d), false), (.tune(a, .inTune), true)
        ] {
            water.follow(Guidance(message), cents: -50)
            #expect(!water.isStill(reduceMotion: false))
            run(&water, for: 3)
            #expect(water.isStill(reduceMotion: false) == rests)

            water.follow(Guidance(message, isFaded: true), cents: -50)
            run(&water, for: 3)
            #expect(water.isStill(reduceMotion: false), "Faded water is still")
        }
    }

    @Test func fadedWaterStopsTurning() {
        var water = Water()
        water.follow(Guidance(.tune(a, .tighten)), cents: -50)
        run(&water, for: 1)
        water.follow(Guidance(.tune(a, .tighten), isFaded: true), cents: -50)
        let (spin, chopTime) = (water.spin, water.chopTime)
        run(&water, for: 1)
        #expect(water.spin == spin && water.chopTime == chopTime)
    }

    @Test func reduceMotionKeepsTheShapeWithoutSpinOrRipple() {
        var water = Water()
        for message in [Guidance.Message.tune(a, .tighten), .ask(a, d), .tune(a, .inTune)] {
            water.follow(Guidance(message), cents: -50)
            run(&water, for: 3, reduceMotion: true)
            #expect(water.look == water.target)
            #expect(water.spin == 0 && water.chopTime == 0 && water.rippleStrength == 0)
            #expect(water.isStill(reduceMotion: true))
        }
        #expect(water.look.rim == 1)
    }
}
