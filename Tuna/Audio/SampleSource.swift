#if DEBUG
import Foundation
import TunaCore

/// What to play the app instead of a guitar. Launch with `-samplePluck` and one of:
/// - what to hear, in order, separated by commas. Each is a pluck in hertz, or `silence`, and lasts
///   two seconds. The last one repeats.
/// - `denied`, as if the player had said no to the microphone.
/// - `busy`, as if something else had the microphone.
enum SampleScript: Equatable {
    case denied
    case busy
    /// Nil is silence.
    case sounds([Double?])

    init?(_ text: String) {
        switch text {
        case "denied": self = .denied
        case "busy": self = .busy
        default:
            var sounds: [Double?] = []
            for item in text.split(separator: ",", omittingEmptySubsequences: false) {
                if item == "silence" {
                    sounds.append(nil)
                } else if let frequency = Double(item), frequency > 0 {
                    sounds.append(frequency)
                } else {
                    return nil
                }
            }
            self = .sounds(sounds)
        }
    }

    static var requested: SampleScript? {
        guard let text = UserDefaults.standard.string(forKey: "samplePluck") else { return nil }
        guard let script = SampleScript(text) else { fatalError("Can't play -samplePluck \(text)") }
        return script
    }
}

/// Plays a script to the app, so it can run without a guitar or a microphone.
final class SampleSource: AudioSource {
    private let script: SampleScript
    private var playing: Task<Void, Never>?

    init(script: SampleScript) {
        self.script = script
    }

    func requestPermission() async -> Bool { script != .denied }

    func start() throws -> AudioFeed {
        stop()
        guard case .sounds(let sounds) = script else { throw Microphone.Failure.noInput }
        let sampleRate = 48_000.0
        let plucks = sounds.map { frequency in
            frequency.map { SamplePluck.samples(frequency: $0, sampleRate: sampleRate, seconds: 2) }
                ?? Array(repeating: 0, count: 96_000)
        }
        let (samples, continuation) = AsyncStream.makeStream(of: [Float].self)
        playing = Task {
            var index = 0
            while !Task.isCancelled {
                let pluck = plucks[index]
                for start in stride(from: 0, to: pluck.count, by: 4_800) where !Task.isCancelled {
                    continuation.yield(Array(pluck[start..<start + 4_800]))
                    try? await Task.sleep(for: .milliseconds(100))
                }
                index = min(index + 1, plucks.count - 1)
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
