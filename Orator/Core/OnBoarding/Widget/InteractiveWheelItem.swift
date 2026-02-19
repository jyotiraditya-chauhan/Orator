//
//  InteractiveWheelItem.swift
//  Braille
//
//  Created by Aditya Chauhan on 30/01/26.
//

import SwiftUI


struct InteractiveWheelItem: View {
    let item: OnboardingItem
    let index: Int
    let currentIndex: Int
    let dragOffset: CGFloat
    
    var body: some View {
        let screenWidth = UIScreen.main.bounds.width
        let dragProgress = dragOffset / screenWidth
        let interpolatedIndex = CGFloat(currentIndex) - dragProgress
        let relativePosition = CGFloat(index) - interpolatedIndex
        let distanceFromCenter = abs(relativePosition)
        
        let opacity = 1.0 - (distanceFromCenter * 1.5)
        let scale = 1.0 - (distanceFromCenter * 0.4)
        
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Text(item.title)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(item.description)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 24)
            }
            .offset(y: -80)
            
            Image(systemName: item.imageName)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 180, height: 180)
                .foregroundColor(.white.opacity(0.9))
                .shadow(color: Color( "6a0dad").opacity(0.6), radius: 25, x: 0, y: 10)
        }
        .frame(width: screenWidth)
        .scaleEffect(max(0.6, scale))
        .opacity(Double(max(0, opacity)))
        .rotationEffect(.degrees(Double(relativePosition) * 20), anchor: UnitPoint(x: 0.5, y: 2.5))
        .offset(x: relativePosition * 200)
        .blur(radius: distanceFromCenter * 2)
    }
}
