import Foundation
import SwiftUI

@main
struct TunaApp: App {
    @State private var listener = Listener(source: Self.makeSource())

    var body: some Scene {
        WindowGroup {
            if !Self.isHostingUnitTests {
                TunerView(listener: listener)
            }
        }
    }

    /// Unit tests run inside the app, which shouldn't open the microphone for them.
    private static var isHostingUnitTests: Bool {
        #if DEBUG
        NSClassFromString("XCTestCase") != nil
        #else
        false
        #endif
    }

    private static func makeSource() -> any AudioSource {
        #if DEBUG
        if let script = SampleScript.requested { return SampleSource(script: script) }
        #endif
        return Microphone()
    }
}
