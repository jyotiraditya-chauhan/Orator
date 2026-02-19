import SwiftUI
import UIKit

struct OnboardingItem: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let imageName: String
}

let onboardingData: [OnboardingItem] = [
    OnboardingItem(
        title: "Your Safe Space",
        description: "Talk freely about ADHD struggles, anxiety, or tough days. I'm here to listen without judgment.",
        imageName: "heart.circle.fill"
    ),
    OnboardingItem(
        title: "Just Speak, I'll Listen",
        description: "Hands-free conversation - no typing needed. Talk naturally and get instant support.",
        imageName: "waveform.circle.fill"
    ),
    OnboardingItem(
        title: "Private & Secure",
        description: "Everything stays on your device. Your thoughts are safe, and help is always available.",
        imageName: "lock.shield.fill"
    )
]

struct OnBoardingView: View {
    @State private var currentIndex: Int = 0
    @State private var dragOffset: CGFloat = 0
    @EnvironmentObject var router: Router
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var animateGradientPosition: Bool = false
    @State private var animateHue: Bool = false
    @State private var animateBrightness: Bool = false
    
    var body: some View {
        ZStack {

            
            VStack(spacing: 0) {
                Spacer().frame(height: 60)
                
                ZStack {
                    ForEach(0..<onboardingData.count, id: \.self) { index in
                        InteractiveWheelItem(
                            item: onboardingData[index],
                            index: index,
                            currentIndex: currentIndex,
                            dragOffset: dragOffset
                        )
                    }
                }
                .frame(height: 500)
                
                Spacer()
                
                VStack(spacing: 40) {
                    HStack(spacing: 8) {
                        ForEach(0..<onboardingData.count, id: \.self) { index in
                            Capsule()
                                .fill(index == currentIndex ? Color.white : Color.white.opacity(0.2))
                                .frame(width: index == currentIndex ? 32 : 8, height: 8)
                                .animation(.easeInOut(duration: 0.3), value: currentIndex)
                        }
                    }
                    
                    Button(action: {
                        if currentIndex < onboardingData.count - 1 {
                            
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                currentIndex += 1
                            }
                        } else {
                        
                            hasCompletedOnboarding = true
                            router.navigateTo(.home)
                        }
                    }) {
                        Text(currentIndex == onboardingData.count - 1 ? "Continue" : "Next")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.white)
                            .cornerRadius(30)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
            .safeAreaPadding(.top)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onChanged { value in
                    let isFirst = currentIndex == 0 && value.translation.width > 0
                    let isLast = currentIndex == onboardingData.count - 1 && value.translation.width < 0
                    
                    if !isFirst && !isLast {
                        dragOffset = value.translation.width
                    }
                }
                .onEnded { value in
                    let threshold: CGFloat = 50
                    
                    if value.translation.width < -threshold {
                        if currentIndex < onboardingData.count - 1 {
                
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                currentIndex += 1
                            }
                        }
                    } else if value.translation.width > threshold {
                        if currentIndex > 0 {

                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                currentIndex -= 1
                            }
                        }
                    }
                    
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        dragOffset = 0
                    }
                }
        )
    }
}
