/// Sound arriving in pieces. The stream ends if the source is interrupted.
struct AudioFeed {
    let sampleRate: Double
    let samples: AsyncStream<[Float]>
}

/// Somewhere sound comes from: the microphone, or a stand-in for it.
protocol AudioSource {
    /// Asks for permission to listen, if it hasn't been settled already.
    func requestPermission() async -> Bool
    func start() throws -> AudioFeed
    func stop()
}
