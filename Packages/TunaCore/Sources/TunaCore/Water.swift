import Foundation

/// How the pool of water looks at one moment.
public struct WaterLook: Hashable, Sendable {
    /// How far the centre sinks (below zero) or rises (above zero). One is about 300 cents off.
    public var height = 0.0
    /// How choppy the surface is, from 0 to 1.
    public var chop = 0.0
    /// How much colour there is, from 0 (grey) to 1.
    public var life = 0.12
    /// How brightly the rim is lit, from 0 to 1.
    public var rim = 0.0
}

/// The pool of water: what it should look like for the latest guidance, and how it gets there.
public struct Water: Sendable {
    /// What the water looks like now.
    public private(set) var look = WaterLook()
    /// What it's changing into.
    public private(set) var target = WaterLook()
    /// How far the vortex's swirl has moved on, in radians. It looks the same every full turn.
    public private(set) var spin = 0.0
    /// The clock for the choppy surface, in seconds.
    public private(set) var chopTime = 0.0
    /// Seconds since the ripple for in tune set out, or nil if there isn't one.
    public private(set) var rippleAge: Double?

    private var isFaded = false
    private var isInTune = false

    public init() {}

    /// How far the ripple has run from the centre. The rim is at 1.
    public var rippleRadius: Double { (rippleAge ?? 0) * 0.8 }

    /// The ripple's strength, which dies away from 1 to 0.
    public var rippleStrength: Double { rippleAge.map { 1 - $0 / Self.rippleLength } ?? 0 }

    /// Takes the latest guidance.
    /// - Parameter cents: how far the string in the guidance was from its note when last heard.
    public mutating func follow(_ guidance: Guidance, cents: Double?) {
        let wasInTune = isInTune
        isInTune = false
        isFaded = guidance.isFaded
        var next = WaterLook()
        switch guidance.message {
        case .pluck:
            break
        case .ask:
            next.chop = 0.45
            next.life = 0.75
        case .tune(_, .inTune):
            isInTune = true
            next.life = 1
            next.rim = 1
        case .tune:
            next.height = height(for: cents ?? 0)
            next.life = 1
        }
        if isFaded { next.life = 0.55 }
        target = next
        if isInTune, !wasInTune { rippleAge = 0 }
        if !isInTune { rippleAge = nil }
    }

    /// Moves the water on.
    /// - Parameter reduceMotion: whether to keep it from spinning and rippling. Its shape and
    ///   colours still ease from one to the next.
    public mutating func advance(by seconds: Double, reduceMotion: Bool) {
        let share = 1 - exp(-seconds * Self.easing)
        for part in [\WaterLook.height, \.chop, \.life, \.rim] {
            look[keyPath: part] += (target[keyPath: part] - look[keyPath: part]) * share
            if abs(target[keyPath: part] - look[keyPath: part]) < 0.001 {
                look[keyPath: part] = target[keyPath: part]
            }
        }
        if reduceMotion {
            rippleAge = nil
        } else {
            if !isFaded {
                let speed = 0.6 + 5 * abs(look.height)
                spin = (spin + (look.height < 0 ? speed : -speed) * seconds).remainder(dividingBy: 2 * .pi)
                chopTime += seconds
            }
            if let age = rippleAge {
                rippleAge = age + seconds < Self.rippleLength ? age + seconds : nil
            }
        }
    }

    /// Whether nothing would change if time went on, so there's no need to keep drawing.
    public func isStill(reduceMotion: Bool) -> Bool {
        guard look == target else { return false }
        if reduceMotion { return true }
        return rippleAge == nil && (isFaded || (look.height == 0 && look.chop == 0))
    }

    /// Steepest near the note, where small differences matter most, but still climbing far away.
    /// It never reaches zero, because only a string that's in tune has flat, blue water.
    private func height(for cents: Double) -> Double {
        let size = 0.1 + 0.9 * log1p(abs(cents) / 12) / log1p(25)
        // Too close to the note to call, so stay on the side it was rather than flip back and forth.
        let isLow = abs(cents) < 1 && target.height != 0 ? target.height < 0 : cents < 0
        return min(size, Self.tallest) * (isLow ? -1 : 1)
    }

    /// Reached more than an octave off. Any taller and the peak would leave the picture.
    private static let tallest = 1.4
    /// How quickly the look closes in on its target, per second.
    private static let easing = 7.0
    /// In seconds.
    private static let rippleLength = 1.4
}
