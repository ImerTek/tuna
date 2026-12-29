import AVFAudio

/// The iPhone's microphone. Sound is passed along in memory and never stored.
final class Microphone: AudioSource {
    enum Failure: Error {
        case noInput
    }

    private var engine: AVAudioEngine?
    private var continuation: AsyncStream<[Float]>.Continuation?
    private var observers: [any NSObjectProtocol] = []

    func requestPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    func start() throws -> AudioFeed {
        stop()
        do {
            return try open()
        } catch {
            stop()
            throw error
        }
    }

    func stop() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        continuation?.finish()
        continuation = nil
        guard let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        self.engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func open() throws -> AudioFeed {
        // Measurement mode turns off the processing meant for voices, which can distort a pitch.
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true)

        let engine = AVAudioEngine()
        self.engine = engine
        let format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Failure.noInput }

        let (samples, continuation) = AsyncStream.makeStream(of: [Float].self, bufferingPolicy: .bufferingNewest(20))
        self.continuation = continuation
        // A tenth of a second, the shortest piece the system supports.
        let bufferSize = AVAudioFrameCount(format.sampleRate / 10)
        try engine.inputNode.installAudioTap(onBus: 0, bufferSize: bufferSize, format: format) { buffer, _ in
            guard case .float(let channel) = buffer.channelData(0) else { return }
            continuation.yield(channel.withUnsafeBufferPointer { Array($0) })
        }

        // A call or a change of microphone stops the engine. End the feed so the listener reopens it.
        observers = [
            (AVAudioSession.interruptionNotification, session as AnyObject),
            (Notification.Name.AVAudioEngineConfigurationChange, engine as AnyObject),
        ].map { name, object in
            NotificationCenter.default.addObserver(forName: name, object: object, queue: nil) { _ in
                continuation.finish()
            }
        }

        try engine.start()
        return AudioFeed(sampleRate: format.sampleRate, samples: samples)
    }
}
