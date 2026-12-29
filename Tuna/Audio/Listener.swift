import Observation
import TunaCore

/// Listens for a plucked string and works out which one it was.
@Observable
final class Listener {
    enum Status {
        case starting
        case listening
        /// The owner of the phone has said no to the microphone.
        case notAllowed
        /// Something else has the microphone, such as a phone call. Keeps trying.
        case unavailable
    }

    struct Heard: Equatable {
        let frequency: Double
        /// Nil when the sound isn't close to any of the tuning's strings.
        let match: StringMatch?
    }

    private(set) var status = Status.starting
    /// The last steady pitch, kept after the string goes quiet.
    private(set) var heard: Heard?
    /// Whether a pitch is sounding right now.
    private(set) var isSounding = false

    /// Always standard when the app opens; other tunings will be a deliberate choice.
    var tuning: Tuning { follower.tuning }

    private var follower = StringFollower(tuning: .standard)
    private let source: any AudioSource

    init(source: any AudioSource) {
        self.source = source
    }

    /// Listens until the task is cancelled, reopening the source if it's interrupted.
    func run() async {
        status = .starting
        guard await source.requestPermission() else {
            status = .notAllowed
            return
        }
        defer {
            source.stop()
            isSounding = false
        }
        while !Task.isCancelled {
            do {
                let feed = try source.start()
                status = .listening
                await follow(feed)
            } catch {
                status = .unavailable
            }
            isSounding = false
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    /// Answers "Which string is this?". Ignored unless the string is one of the two on offer, since
    /// another pluck may have settled the question just before the tap.
    func choose(_ string: GuitarString) {
        guard let heard, case .unsure(let lower, let higher) = heard.match,
              string == lower || string == higher else { return }
        self.heard = Heard(frequency: heard.frequency, match: follower.choose(string, at: heard.frequency))
    }

    private func follow(_ feed: AudioFeed) async {
        var tracker = PitchTracker(sampleRate: feed.sampleRate)
        for await samples in feed.samples {
            let frequency = tracker.add(samples)
            isSounding = frequency != nil
            if let frequency {
                heard = Heard(frequency: frequency, match: follower.match(for: frequency))
            }
        }
    }
}
