import SwiftUI

@main
struct CampusPassApp: App {
    init() { MziziType.install() }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
