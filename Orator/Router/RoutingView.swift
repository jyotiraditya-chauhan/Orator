import Foundation
import SwiftUI
import Combine

struct RoutingView<Root: View>: View {
    @EnvironmentObject var router: Router
    let root: () -> Root
    
    init(@ViewBuilder root: @escaping () -> Root) {
        self.root = root
    }
    
    var body: some View {
        NavigationStack(path: $router.stack) {
            root()
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .splash:
                        SplashView()
                    case .home:
                        HomeView().navigationBarBackButtonHidden(true)
                        
                    case .onboarding:
                        OnBoardingView().navigationBarBackButtonHidden(true)
                    }
                }
        }
    }
}
