import Testing
import TunaCore
@testable import Tuna

@MainActor
struct ListenerTests {
    /// Hands over one pluck per start, then ends as if interrupted.
    private final class ScriptedSource: AudioSource {
        var isAllowed = true
        var failuresLeft = 0
        var frequencies: [Double]
        private(set) var starts = 0
        private(set) var isRunning = false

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
            if !frequencies.isEmpty {
                let frequency = frequencies.removeFirst()
                continuation.yield(SamplePluck.samples(frequency: frequency, sampleRate: 48_000, seconds: 0.3))
                continuation.finish()
            }
            return AudioFeed(sampleRate: 48_000, samples: samples)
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

        try await wait { listener.heard?.match?.string.number == 5 }
        try await wait { listener.heard?.match?.string.number == 3 }
        #expect(source.starts >= 3)

        running.cancel()
        await running.value
        #expect(!source.isRunning)
        #expect(!listener.isSounding)
        #expect(listener.heard != nil)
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
