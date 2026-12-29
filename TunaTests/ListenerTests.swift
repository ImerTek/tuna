import Foundation
import Testing
import TunaCore
@testable import Tuna

@MainActor
struct ListenerTests {
    /// Hands over one pluck per start, then ends as if interrupted. Once it runs out, the feed stays
    /// open for `pluck(_:)`.
    private final class ScriptedSource: AudioSource {
        var isAllowed = true
        var failuresLeft = 0
        var frequencies: [Double]
        private(set) var starts = 0
        private(set) var isRunning = false
        private var continuation: AsyncStream<[Float]>.Continuation?

        init(_ frequencies: [Double]) {
            self.frequencies = frequencies
        }

        func requestPermission() async -> Bool { isAllowed }

        func start() throws -> AudioFeed {
            starts += 1
            if failuresLeft > 0 {
                failuresLeft -= 1
                throw Microphone.Failure.noInput
            }
            isRunning = true
            let (samples, continuation) = AsyncStream.makeStream(of: [Float].self)
            self.continuation = continuation
            if !frequencies.isEmpty {
                pluck(frequencies.removeFirst())
                continuation.finish()
            }
            return AudioFeed(sampleRate: 48_000, samples: samples)
        }

        func pluck(_ frequency: Double) {
            continuation?.yield(SamplePluck.samples(frequency: frequency, sampleRate: 48_000, seconds: 0.3))
        }

        func fallSilent() {
            continuation?.yield(Array(repeating: 0, count: 14_400))
        }

        func stop() { isRunning = false }
    }

    private func wait(for condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        try #require(condition())
    }

    @Test func recognizesAStringAndRecoversFromInterruptions() async throws {
        let source = ScriptedSource([110, 196])
        source.failuresLeft = 1
        let listener = Listener(source: source)
        let running = Task { await listener.run() }

        try await wait { listener.heard?.match?.string?.number == 5 }
        try await wait { listener.heard?.match?.string?.number == 3 }
        #expect(source.starts >= 3)

        running.cancel()
        await running.value
        #expect(!source.isRunning)
        #expect(!listener.isSounding)
        #expect(listener.heard != nil)
    }

    /// Plucks a string some cents away from A, and waits until the listener has heard it.
    private func pluck(_ centsFromA: Double, on source: ScriptedSource, heardBy listener: Listener) async throws {
        let frequency = 110 * pow(2, centsFromA / 1200)
        source.pluck(frequency)
        try await wait { listener.heard.map { abs(1200 * log2($0.frequency / frequency)) < 5 } ?? false }
    }

    private func listening(_ body: (ScriptedSource, Listener) async throws -> Void) async throws {
        let source = ScriptedSource([])
        let listener = Listener(source: source)
        let running = Task { await listener.run() }
        defer { running.cancel() }
        try await wait { listener.status == .listening }
        try await body(source, listener)
    }

    @Test func keepsToAStringTurnedThroughTheUnsureZoneUntilAnotherIsPlucked() async throws {
        try await listening { source, listener in
            for cents in stride(from: 0.0, through: 360, by: 40) {
                try await pluck(cents, on: source, heardBy: listener)
                #expect(listener.heard?.match?.string?.name == "A", "\(cents) cents")
            }
            // G, in tune.
            try await pluck(1000, on: source, heardBy: listener)
            #expect(listener.heard?.match?.string?.name == "G")
        }
    }

    @Test func asksWhichStringAndKeepsToTheAnswer() async throws {
        try await listening { source, listener in
            let strings = listener.tuning.strings
            try await pluck(300, on: source, heardBy: listener)
            #expect(listener.heard?.match == .unsure(strings[1], strings[2]))

            listener.choose(strings[5])
            #expect(listener.heard?.match == .unsure(strings[1], strings[2]), "High E wasn't on offer")

            listener.choose(strings[1])
            #expect(listener.heard?.match?.string?.name == "A")
            for cents in [300.0, 265, 230] {
                try await pluck(cents, on: source, heardBy: listener)
                #expect(listener.heard?.match?.string?.name == "A", "\(cents) cents")
            }
        }
    }

    @Test func guidesAStringIntoTuneAndKeepsTheWordsWhenItFades() async throws {
        try await listening { source, listener in
            let a = listener.tuning.strings[1]
            #expect(listener.guidance == Guidance(.pluck))

            for (cents, instruction) in [(-60.0, Instruction.tighten), (-12, .tightenALittle), (0, .almostThere)] {
                try await pluck(cents, on: source, heardBy: listener)
                #expect(listener.guidance == Guidance(.tune(a, instruction)))
            }
            // Each pluck is 0.3 seconds of sound, so two more pass the half second.
            source.pluck(110)
            source.pluck(110)
            try await wait { listener.guidance == Guidance(.tune(a, .inTune)) }

            source.fallSilent()
            try await wait { !listener.isSounding }
            #expect(listener.guidance == Guidance(.tune(a, .inTune), isFaded: true))

            // A stray sound mustn't change how far off the water shows.
            let cents = try #require(listener.cents)
            #expect(abs(cents) < 3)
            try await pluck(2600, on: source, heardBy: listener)
            #expect(listener.heard?.match == nil)
            #expect(listener.cents == cents)

            // D, a little flat.
            try await pluck(488, on: source, heardBy: listener)
            #expect(listener.guidance == Guidance(.tune(listener.tuning.strings[2], .tightenALittle)))
        }
    }

    @Test func takesTheAnswerAfterTheStringHasFaded() async throws {
        try await listening { source, listener in
            let strings = listener.tuning.strings
            try await pluck(300, on: source, heardBy: listener)
            #expect(listener.guidance == Guidance(.ask(strings[1], strings[2])))

            // A stray sound far above every string mustn't take the question away.
            try await pluck(2600, on: source, heardBy: listener)
            #expect(listener.heard?.match == nil)
            source.fallSilent()
            try await wait { !listener.isSounding }
            #expect(listener.guidance == Guidance(.ask(strings[1], strings[2]), isFaded: true))

            listener.choose(strings[2])
            #expect(listener.guidance == Guidance(.tune(strings[2], .tightenALot), isFaded: true))
        }
    }

    @Test func neverStartsWithoutPermission() async {
        let source = ScriptedSource([110])
        source.isAllowed = false
        let listener = Listener(source: source)
        await listener.run()
        #expect(listener.status == .notAllowed)
        #expect(source.starts == 0)
    }

    @Test func opensInStandardTuning() {
        #expect(Listener(source: ScriptedSource([])).tuning == .standard)
    }
}
