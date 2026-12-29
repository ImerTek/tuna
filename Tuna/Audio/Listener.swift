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
    /// How far the last known string was from its note. Kept through stray and unsure sounds, as the
    /// guidance is.
    private(set) var cents: Double?
    /// Whether a pitch is sounding right now.
    private(set) var isSounding = false
    /// What to tell the player.
    var guidance: Guidance { guide.guidance }

    /// Always standard when the app opens; other tunings will be a deliberate choice.
    var tuning: Tuning { follower.tuning }

    private var follower = StringFollower(tuning: .standard)
    private var guide = StringGuide()
    /// Seconds of sound taken in so far, which is the guide's clock.
    private var time = 0.0
    /// The pitch behind the latest "Which string is this?".
    private var unsureFrequency: Double?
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
            goQuiet()
        }
        while !Task.isCancelled {
            do {
                let feed = try source.start()
                status = .listening
                await follow(feed)
            } catch {
                status = .unavailable
            }
            goQuiet()
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    /// Answers "Which string is this?". Ignored unless the string is one of the two on offer, since
    /// another pluck may have settled the question just before the tap.
    func choose(_ string: GuitarString) {
        guard case .ask(let lower, let higher) = guidance.message, let unsureFrequency,
              string == lower || string == higher else { return }
        take(follower.choose(string, at: unsureFrequency), at: unsureFrequency)
        if !isSounding { guide.fade() }
    }

    private func follow(_ feed: AudioFeed) async {
        var tracker = PitchTracker(sampleRate: feed.sampleRate)
        for await samples in feed.samples {
            time += Double(samples.count) / feed.sampleRate
            if let frequency = tracker.add(samples) {
                isSounding = true
                take(follower.match(for: frequency), at: frequency)
            } else {
                goQuiet()
            }
        }
    }

    private func take(_ match: StringMatch?, at frequency: Double) {
        heard = Heard(frequency: frequency, match: match)
        switch match {
        case .known(_, let cents): self.cents = cents
        case .unsure: unsureFrequency = frequency
        case nil: break
        }
        guide.hear(match, at: time)
    }

    private func goQuiet() {
        isSounding = false
        guide.fade()
    }
}
