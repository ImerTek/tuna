import Testing
@testable import Tuna

@MainActor
struct SampleScriptTests {
    @Test func readsEachKindOfScript() {
        #expect(SampleScript("denied") == .denied)
        #expect(SampleScript("busy") == .busy)
        #expect(SampleScript("silence") == .sounds([nil]))
        #expect(SampleScript("130.8") == .sounds([130.8]))
        #expect(SampleScript("104,silence,110") == .sounds([104, nil, 110]))
    }

    @Test(arguments: ["", "guitar", "110,", "0", "-110"])
    func refusesAnythingElse(text: String) {
        #expect(SampleScript(text) == nil)
    }
}
