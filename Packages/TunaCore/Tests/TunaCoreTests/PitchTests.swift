import Foundation
import Testing
@testable import TunaCore

struct PitchTests {
    private func cents(_ heard: Double, from expected: Double) -> Double {
        abs(1200 * log2(heard / expected))
    }

    private func track(_ samples: [Float], sampleRate: Double) -> Double? {
        var tracker = PitchTracker(sampleRate: sampleRate)
        return tracker.add(samples)
    }

    private func noise(count: Int, level: Float) -> [Float] {
        var state: UInt64 = 42
        return (0..<count).map { _ in
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return (Float(state >> 40) / Float(1 << 24) * 2 - 1) * level
        }
    }

    @Test(arguments: Tuning.standard.strings, [44_100.0, 48_000.0])
    func hearsEveryStringWithinTwoCents(string: GuitarString, sampleRate: Double) throws {
        for detune in [-150.0, -30, 0, 7, 120] {
            let frequency = string.note.frequency * pow(2, detune / 1200)
            let pluck = SamplePluck.samples(frequency: frequency, sampleRate: sampleRate, seconds: 0.25)
            let heard = try #require(track(pluck, sampleRate: sampleRate))
            #expect(cents(heard, from: frequency) < 2, "\(heard) Hz for \(frequency) Hz")
        }
    }

    @Test func hearsALowStringWhoseFundamentalIsNearlyMissing() throws {
        let pluck = SamplePluck.samples(
            frequency: 82.41, sampleRate: 48_000, seconds: 0.25, harmonics: [0.03, 1, 0.3, 0.5, 0.2]
        )
        #expect(cents(try #require(track(pluck, sampleRate: 48_000)), from: 82.41) < 2)
    }

    @Test func hearsAQuietStringOverRoomNoise() throws {
        let pluck = SamplePluck.samples(frequency: 110, sampleRate: 48_000, seconds: 0.25, level: 0.004)
        let noisy = zip(pluck, noise(count: pluck.count, level: 0.0004)).map { $0 + $1 }
        #expect(cents(try #require(track(noisy, sampleRate: 48_000)), from: 110) < 5)
    }

    @Test func hearsNothingInSilenceOrNoise() {
        #expect(track([Float](repeating: 0, count: 24_000), sampleRate: 48_000) == nil)
        #expect(track(noise(count: 24_000, level: 0.1), sampleRate: 48_000) == nil)
    }

    @Test func answersWithinAFifthOfASecond() {
        let pluck = SamplePluck.samples(frequency: 82.41, sampleRate: 48_000, seconds: 0.2)
        #expect(track(pluck, sampleRate: 48_000) != nil)
    }

    @Test func followsAChangeOfStringInSmallPieces() throws {
        var tracker = PitchTracker(sampleRate: 48_000)
        var heard: [Double] = []
        for frequency in [110.0, 196.0] {
            let pluck = SamplePluck.samples(frequency: frequency, sampleRate: 48_000, seconds: 0.4)
            var latest: Double?
            for start in stride(from: 0, to: pluck.count, by: 1_024) {
                latest = tracker.add(Array(pluck[start..<min(start + 1_024, pluck.count)]))
            }
            heard.append(try #require(latest))
        }
        #expect(cents(heard[0], from: 110) < 2)
        #expect(cents(heard[1], from: 196) < 2)
    }
}
