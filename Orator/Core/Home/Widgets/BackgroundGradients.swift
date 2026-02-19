//
//  BackgroundGradients.swift
//  Orator
//
//  Created by Aditya Chauhan on 19/02/26.
//

import SwiftUI

struct BokehBackgroundView: View {
    @State private var animate = false
    
    private let orbColors: [Color] = [
        Color(red: 106/255, green: 13/255, blue: 173/255),
        Color(red: 59/255,  green: 0/255,  blue: 135/255),
        Color(red: 176/255, green: 11/255, blue: 105/255),
        Color(red: 26/255,  green: 42/255, blue: 108/255),
        Color(red: 74/255,  green: 14/255, blue: 143/255)
    ]

    private let orbSizes: [CGFloat] = [220, 180, 260, 200, 150]

    var body: some View {
        ZStack {
            Color(red: 5/255, green: 2/255, blue: 10/255)

            GeometryReader { proxy in
                ForEach(0..<5) { i in
                    Circle()
                        .fill(orbColors[i])
                        .frame(width: orbSizes[i], height: orbSizes[i])
                        .blur(radius: 60)
                        .opacity(0.55)
                        .position(
                            x: animate
                                ? proxy.size.width  * [0.8, 0.2, 0.6, 0.1, 0.9][i]
                                : proxy.size.width  * [0.2, 0.7, 0.1, 0.85, 0.4][i],
                            y: animate
                                ? proxy.size.height * [0.1, 0.8, 0.5, 0.3, 0.7][i]
                                : proxy.size.height * [0.6, 0.2, 0.9, 0.7, 0.1][i]
                        )
                        .animation(
                            .easeInOut(duration: [12, 15, 10, 18, 13][i])
                                .repeatForever(autoreverses: true),
                            value: animate
                        )
                }
            }
        }
        .onAppear { animate = true }
        .ignoresSafeArea()
    }
}

