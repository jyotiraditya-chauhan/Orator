import SwiftUI

struct SplashView: View {
    @State private var startContentAnimation = false
    @State private var logoScale: CGFloat = 0.5
    @State private var logoOpacity: Double = 0
    @State private var orbRotation: Double = 0
    
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @EnvironmentObject var router: Router
    
    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                SplashLogoView(rotation: orbRotation)
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)
                
                VStack(spacing: 12) {
                    Text("Orator")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(.white)
                        .opacity(logoOpacity)
                    
                    Text("Your AI Language Coach")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundColor(.white.opacity(0.6))
                        .opacity(startContentAnimation ? 1 : 0)
                }
                
                Spacer()
            }
            .padding(.horizontal, 20)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.0)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            withAnimation(.easeOut(duration: 1.2).delay(0.3)) {
                startContentAnimation = true
            }
            
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                orbRotation = 360
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    if hasCompletedOnboarding {
                        router.navigateTo(.home)
                    } else {
                        router.push(.onboarding)
                    }
                }
            }
        }
    }
}

#Preview {
    SplashView()
        .environmentObject(Router())
}

struct SplashLogoView: View {
    let rotation: Double
    
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.purple.opacity(0.4),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 40,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .blur(radius: 30)
            
            Circle()
                .fill(
                    AngularGradient(
                        colors: [
                            Color.blue,
                            Color.purple,
                            Color.pink,
                            Color.purple,
                            Color.blue
                        ],
                        center: .center,
                        angle: .degrees(rotation)
                    )
                )
                .frame(width: 120, height: 120)
                .blur(radius: 12)
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white,
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 50
                    )
                )
                .frame(width: 100, height: 100)
                .blur(radius: 8)
            
            Image(systemName: "mic.fill")
                .font(.system(size: 36))
                .foregroundColor(.white)
        }
    }
}
