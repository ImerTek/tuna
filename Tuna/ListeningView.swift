import SwiftUI
import TunaCore
import UIKit

/// A bare screen for testing string recognition and guidance with real guitars. It isn't the app's
/// design, which is in docs/DESIGN.md.
struct ListeningView: View {
    let listener: Listener

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(statusText)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("status")
                if listener.status == .notAllowed {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.borderedProminent)
                }
                if listener.status == .listening || listener.heard != nil {
                    Text(listener.guidance.words)
                        .font(.title)
                        .opacity(listener.guidance.isFaded ? 0.6 : 1)
                        .accessibilityIdentifier("guidance")
                }
                if let heard = listener.heard {
                    readings(heard)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .task(id: scenePhase == .background) {
            // Your hands are on the guitar, so don't let the screen lock.
            let isOpen = scenePhase != .background
            UIApplication.shared.isIdleTimerDisabled = isOpen
            if isOpen { await listener.run() }
        }
    }

    private func readings(_ heard: Listener.Heard) -> some View {
        VStack(spacing: 8) {
            Text(stringText(heard.match))
                .font(.largeTitle.bold())
                .accessibilityIdentifier("string")
            if case .known(_, let cents) = heard.match {
                Text("\(cents, format: .number.precision(.fractionLength(0)).sign(strategy: .always())) cents")
            }
            if case .ask(let lower, let higher) = listener.guidance.message {
                HStack {
                    ForEach([lower, higher], id: \.self) { string in
                        Button(string.name) { listener.choose(string) }
                    }
                }
                .buttonStyle(.bordered)
            }
            Text("\(heard.frequency, format: .number.precision(.fractionLength(1))) Hz")
            Text("Nearest note: \(noteName(heard.frequency))")
        }
        .monospacedDigit()
        .opacity(listener.isSounding ? 1 : 0.6)
        .accessibilityElement(children: .contain)
    }

    private var statusText: LocalizedStringKey {
        switch listener.status {
        case .starting: "Starting…"
        case .listening: listener.isSounding ? "Hearing a string" : "Listening"
        case .notAllowed: "Tuna needs the microphone to hear your guitar. You can allow it in Settings."
        case .unavailable: "The microphone is busy. Tuna will keep trying."
        }
    }

    private func stringText(_ match: StringMatch?) -> LocalizedStringKey {
        switch match {
        case .known(let string, _): "String \(string.number): \(string.name)"
        case .unsure(let lower, let higher): "\(lower.name) or \(higher.name)"
        case nil: "Not a string I know"
        }
    }

    private func noteName(_ frequency: Double) -> String {
        let note = Note(nearestTo: frequency)
        return "\(note.name)\(note.octave)"
    }
}
