#if DEBUG
import Foundation
import TunaCore

/// Plays an invented string to the app, so it can run without a guitar or a microphone.
/// Launch with `-samplePluck 110` to choose it.
final class SampleSource: AudioSource {
    static var requestedFrequency: Double? {
        let frequency = UserDefaults.standard.double(forKey: "samplePluck")
        return frequency > 0 ? frequency : nil
    }

    private let frequency: Double
    private var playing: Task<Void, Never>?

    init(frequency: Double) {
        self.frequency = frequency
    }

    func requestPermission() async -> Bool { true }

    func start() throws -> AudioFeed {
        stop()
        let sampleRate = 48_000.0
        let pluck = SamplePluck.samples(frequency: frequency, sampleRate: sampleRate, seconds: 2)
        let (samples, continuation) = AsyncStream.makeStream(of: [Float].self)
        playing = Task {
            while !Task.isCancelled {
                for start in stride(from: 0, to: pluck.count, by: 4_800) where !Task.isCancelled {
                    continuation.yield(Array(pluck[start..<start + 4_800]))
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
            continuation.finish()
        }
        return AudioFeed(sampleRate: sampleRate, samples: samples)
    }

    func stop() {
        playing?.cancel()
        playing = nil
    }
}
#endif
