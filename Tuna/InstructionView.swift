import SwiftUI
import TunaCore
import UIKit

/// The words that go with the pool: the string's name and what to do about it, which string it is,
/// or what's wrong with the microphone.
struct InstructionView: View {
    let listener: Listener

    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .largeTitle) private var nameSize = 44.0

    var body: some View {
        ZStack(alignment: .top) {
            // Holds room for the tallest words, so the pool doesn't move when they change.
            ForEach(tallest, id: \.self) { message(Guidance($0)) }
                .hidden()
            switch listener.status {
            case .starting:
                EmptyView()
            case .listening:
                message(listener.guidance)
            case .notAllowed:
                VStack(spacing: 16) {
                    statusText("Tuna needs the microphone to hear your guitar. You can allow it in Settings.")
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Color.poolBackground)
                }
            case .unavailable:
                statusText("The microphone is busy. Tuna will keep trying.")
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal)
        .padding(.bottom)
    }

    private var tallest: [Guidance.Message] {
        let strings = listener.tuning.strings
        return [.tune(strings[0], .tightenALittle), .ask(strings[0], strings[1])]
    }

    @ViewBuilder
    private func message(_ guidance: Guidance) -> some View {
        switch guidance.message {
        case .pluck:
            words(guidance)
        case .ask(let lower, let higher):
            // Never dimmed, because it can still be answered after the string fades.
            VStack(spacing: 14) {
                words(guidance)
                HStack(spacing: 14) {
                    ForEach([lower, higher], id: \.self) { string in
                        Button { listener.choose(string) } label: {
                            Text(string.name)
                                .font(.largeTitle.weight(.semibold))
                                .padding(.horizontal, 20)
                                .frame(minWidth: 96, minHeight: 64)
                                .background { Capsule().strokeBorder(.tint) }
                                .contentShape(.capsule)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        case .tune(let string, _):
            VStack(spacing: 6) {
                Text(string.name)
                    .font(.system(size: nameSize, weight: .semibold))
                    .accessibilityIdentifier("string")
                words(guidance)
            }
            .opacity(guidance.isFaded ? 0.6 : 1)
            .animation(.default, value: guidance.isFaded)
        }
    }

    private func words(_ guidance: Guidance) -> some View {
        Text(guidance.words)
            .font(.title.weight(.medium))
            .accessibilityIdentifier("guidance")
    }

    private func statusText(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.title3)
            .accessibilityIdentifier("status")
    }
}
