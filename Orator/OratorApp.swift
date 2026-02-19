import SwiftUI

@main
struct OratorApp: App {
    @StateObject private var router = Router()
    var body: some Scene {
        WindowGroup {
            RoutingView {
                SplashView()
            }
            .environmentObject(router)
        }
    }
}
