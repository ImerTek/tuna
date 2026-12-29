/// What to do about the string that was heard. The raw values are the words the player sees.
public enum Instruction: String, Hashable, Sendable {
    case tightenALot = "Tighten a lot"
    case tighten = "Tighten"
    case tightenALittle = "Tighten a little"
    case almostThere = "Almost there"
    case loosenALittle = "Loosen a little"
    case loosen = "Loosen"
    case loosenALot = "Loosen a lot"
    case inTune = "In tune"
}

/// What the player is told.
public struct Guidance: Hashable, Sendable {
    public enum Message: Hashable, Sendable {
        /// Nothing has been heard yet.
        case pluck
        /// It could be either of these strings, thicker first.
        case ask(GuitarString, GuitarString)
        case tune(GuitarString, Instruction)
    }

    public var message: Message
    /// Whether the string has gone quiet. The message stays as it was.
    public var isFaded: Bool

    public init(_ message: Message, isFaded: Bool = false) {
        self.message = message
        self.isFaded = isFaded
    }

    /// The message in words, without the string's name.
    public var words: String {
        switch message {
        case .pluck: "Pluck a string"
        case .ask: "Which string is this?"
        case .tune(_, let instruction): instruction.rawValue
        }
    }
}

/// Decides what to tell the player from one match after another, without flickering between two
/// instructions or calling a string in tune when it's only passing through the note.
public struct StringGuide: Sendable {
    public private(set) var guidance = Guidance(.pluck)
    /// How the string being tuned is doing. Kept through stray sounds, unsure ones and silence.
    private var progress: Progress?

    public init() {}

    /// Takes the latest match, or nil for a sound that isn't one of the strings.
    /// - Parameter time: when it was heard, in seconds from any fixed point.
    public mutating func hear(_ match: StringMatch?, at time: Double) {
        switch match {
        case .known(let string, let cents):
            var current = progress ?? Progress(string: string, cents: cents)
            if current.string != string { current = Progress(string: string, cents: cents) }
            current.update(cents: cents, at: time)
            progress = current
            guidance = Guidance(.tune(string, current.instruction))
        case .unsure(let lower, let higher):
            progress?.closeSince = nil
            guidance = Guidance(.ask(lower, higher))
        case nil:
            fade()
        }
    }

    /// The string has gone quiet. The message stays, and the half second for in tune starts again.
    public mutating func fade() {
        progress?.closeSince = nil
        if guidance.message != .pluck { guidance.isFaded = true }
    }
}

private struct Progress {
    let string: GuitarString
    /// When the pitch last came close enough to be in tune, or nil if it isn't that close now.
    var closeSince: Double?
    private var isInTune = false
    /// The position in `steps`, from far too low to far too high.
    private var step: Int

    init(string: GuitarString, cents: Double) {
        self.string = string
        step = Self.boundaries.count { cents > $0.cents }
    }

    var instruction: Instruction {
        isInTune ? .inTune : Self.steps[step]
    }

    mutating func update(cents: Double, at time: Double) {
        while step < Self.boundaries.count,
              cents >= Self.boundaries[step].cents + Self.boundaries[step].slack { step += 1 }
        while step > 0,
              cents <= Self.boundaries[step - 1].cents - Self.boundaries[step - 1].slack { step -= 1 }

        if abs(cents) > Self.leavesInTune { isInTune = false }
        guard abs(cents) <= Self.countsAsInTune else {
            closeSince = nil
            return
        }
        let since = closeSince ?? time
        closeSince = since
        if time - since >= Self.inTuneHold { isInTune = true }
    }

    private static let steps: [Instruction] = [
        .tightenALot, .tighten, .tightenALittle, .almostThere, .loosenALittle, .loosen, .loosenALot
    ]

    /// Where one step meets the next, and how far past it the pitch must go to change the words.
    private static let boundaries: [(cents: Double, slack: Double)] = [
        (-100, 10), (-20, 3), (-4, 1), (4, 1), (20, 3), (100, 10)
    ]

    private static let countsAsInTune = 3.0
    private static let leavesInTune = 6.0
    /// In seconds.
    private static let inTuneHold = 0.5
}
