import SwiftUI
import TunaCore
import UIKit

/// The main screen: the pool of water, with the string's name and what to do about it.
struct TunerView: View {
    let listener: Listener

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("viewingAngle") private var viewingAngle = ViewingAngleSlider.start

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                TunerLayout(screen: screen.size) {
                    PoolView(guidance: listener.guidance, cents: listener.cents, viewingAngle: viewingAngle)
                        .overlay(alignment: .trailing) { ViewingAngleSlider(angle: $viewingAngle) }
                    InstructionView(listener: listener)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.poolBackground, ignoresSafeAreaEdges: .all)
        .tint(Color(red: 0.345, green: 0.769, blue: 0.961))
        .task(id: scenePhase == .background) {
            // Your hands are on the guitar, so don't let the screen lock.
            let isOpen = scenePhase != .background
            UIApplication.shared.isIdleTimerDisabled = isOpen
            if isOpen { await listener.run() }
        }
    }
}

/// Puts the words under a square pool, or beside it when the screen is wider than it's tall. The
/// words get all the room they need. The pool takes what's left, and once it can't shrink any
/// further the content grows taller than the screen.
private struct TunerLayout: Layout {
    let screen: CGSize

    private static let smallestPool = 200.0

    private struct Plan {
        var pool: CGRect
        var words: CGRect
        var height: Double
    }

    private func plan(_ subviews: Subviews) -> Plan {
        func wordsHeight(width: Double) -> Double {
            subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        }
        if screen.width > screen.height {
            let side = min(screen.height, screen.width / 2)
            let width = screen.width - side
            let words = wordsHeight(width: width)
            let height = max(screen.height, words)
            return Plan(
                pool: CGRect(x: 0, y: (height - side) / 2, width: side, height: side),
                words: CGRect(x: side, y: (height - words) / 2, width: width, height: words),
                height: height
            )
        }
        let words = wordsHeight(width: screen.width)
        let side = min(screen.width, max(Self.smallestPool, screen.height - words))
        let height = max(screen.height, side + words)
        let top = (height - side - words) / 2
        return Plan(
            pool: CGRect(x: (screen.width - side) / 2, y: top, width: side, height: side),
            words: CGRect(x: 0, y: top + side, width: screen.width, height: words),
            height: height
        )
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: screen.width, height: plan(subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = plan(subviews)
        for (subview, frame) in zip(subviews, [plan.pool, plan.words]) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }
}
