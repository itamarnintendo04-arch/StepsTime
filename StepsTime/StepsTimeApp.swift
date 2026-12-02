import SwiftUI

@main
struct StepsTimeApp: App {
    @State private var counter = StepCounter()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(counter)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .preferredColorScheme(.light)
        }
    }
}
