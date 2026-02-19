//
//  HomeView.swift
//  Orator
//
//  Created by Aditya on 19/02/26.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var isListening = false
    
    var body: some View {
        ZStack {


            BokehBackgroundView()

            ParticlesView()
                .opacity(0.6)


            if viewModel.conversationHistory.isEmpty {
                welcomeView
            } else {
                chatScrollView
            }


            VStack {
                LinearGradient(
                    colors: [Color.black, Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 120)

                Spacer()

                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 200)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .allowsHitTesting(false)


            VStack {

                if !viewModel.conversationHistory.isEmpty {
                    HStack(spacing: 16) {
                        MorphingOrbView(
                            isListening: isListening,
                            audioLevel: viewModel.audioLevel,
                            size: .small
                        )
                        .frame(width: 60, height: 60)

                        Spacer()

                        Button(action: {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                viewModel.clearConversation()
                            }
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                }

                Spacer()


                if !viewModel.conversationHistory.isEmpty,
                   !viewModel.transcribedText.isEmpty,
                   viewModel.isRecording {
                    VStack(spacing: 6) {
                        HStack {
                            Circle().fill(Color.red).frame(width: 6, height: 6)
                            Text("You")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.5))
                                .textCase(.uppercase)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Text(viewModel.transcribedText)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundColor(.white.opacity(0.9))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.purple.opacity(0.15))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }


                minimalistMicButton
                    .padding(.vertical, 24)
            }
        }
        .alert("Microphone Access Required", isPresented: $viewModel.showPermissionAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Settings") {
                viewModel.openSettings()
            }
        } message: {
            Text("Orator needs microphone access to listen and support you.")
        }
        .alert("Apple Intelligence Required", isPresented: $viewModel.showModelUnavailableAlert) {
            Button("OK", role: .cancel) { }
            Button("Settings") {
                viewModel.openSettings()
            }
        } message: {
            Text(viewModel.modelUnavailableMessage)
        }
    }
    

    private var welcomeView: some View {
        VStack(spacing: 0) {
            Spacer()

            MorphingOrbView(
                isListening: isListening,
                audioLevel: viewModel.audioLevel,
                size: .large
            )
            .frame(width: 280, height: 280)

            VStack(spacing: 12) {
                Text("I'm Here")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundColor(.white)

                Text("For You")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundColor(.white)

                Text("Tap to start talking")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.top, 8)
            }
            .opacity(isListening ? 0 : 1)
            .animation(.easeInOut(duration: 0.3), value: isListening)

            Spacer()
        }
    }
    

    private var chatScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 20) {

                    Color.clear.frame(height: 100)

                    ForEach(viewModel.conversationHistory) { message in
                        SimpleMessageBubble(message: message)
                            .id(message.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity
                            ))
                    }

                    if viewModel.isProcessing {
                        HStack(spacing: 10) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white.opacity(0.6)))
                                .scaleEffect(0.9)
                            Text("Thinking...")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .padding(.vertical, 12)
                    }


                    Color.clear.frame(height: 150)
                }
                .padding(.horizontal, 20)
            }
            .onChange(of: viewModel.conversationHistory.count) { _ in
                if let lastMessage = viewModel.conversationHistory.last {
                    withAnimation(.easeOut(duration: 0.3)) {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
        }
    }
    

    private var minimalistMicButton: some View {
        VStack(spacing: 12) {
            Button(action: {
                handleMicrophoneTap()
            }) {
                ZStack {

                    Circle()
                        .fill(
                            viewModel.isContinuousMode ?
                            Color.green.opacity(0.2) :
                            Color.purple.opacity(0.2)
                        )
                        .frame(width: 64, height: 64)
                    

                    Image(systemName: viewModel.isContinuousMode ? "stop.fill" : "mic.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(
                            viewModel.isContinuousMode ?
                            Color.green :
                            Color.white
                        )
                }
                .scaleEffect(viewModel.isContinuousMode || isListening ? 1.0 : 0.95)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: viewModel.isContinuousMode)
            }
            .disabled(viewModel.isProcessing && !viewModel.isContinuousMode)
            

            if viewModel.isContinuousMode {
                HStack(spacing: 6) {
                    Circle()
                        .fill(
                            viewModel.isRecording ? Color.green :
                            viewModel.isSpeaking ? Color.purple :
                            Color.white.opacity(0.3)
                        )
                        .frame(width: 6, height: 6)
                        .animation(.easeInOut(duration: 0.8).repeatForever(), value: viewModel.isRecording)
                    
                    Text(
                        viewModel.isSpeaking ? "Speaking..." :
                        viewModel.isRecording ? "Listening..." :
                        "Waiting..."
                    )
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                }
                .transition(.opacity)
            } else {
                Text("Tap to continue")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }
    

    private func handleMicrophoneTap() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        if viewModel.isContinuousMode {
            viewModel.stopContinuousMode()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isListening = false
            }
        } else {
            viewModel.requestMicrophonePermission { granted in
                if granted {
                    viewModel.startContinuousMode()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        isListening = true
                    }
                }
            }
        }
    }
}

struct SimpleMessageBubble: View {
    let message: ConversationMessage
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if message.isUser {

                VStack(alignment: .leading, spacing: 6) {
                    Text("You")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text(message.text)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
            
                VStack(alignment: .leading, spacing: 12) {
                
                    HStack(spacing: 8) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Color(red: 0.5, green: 0.3, blue: 0.8))
                        
                        Text("Orator")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    

                    Text(message.text.isEmpty && !message.isComplete ? "..." : message.text)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.12, green: 0.15, blue: 0.22).opacity(0.1),
                                    Color(red: 0.18, green: 0.12, blue: 0.20).opacity(0.25),
                                    Color(red: 0.25, green: 0.15, blue: 0.25).opacity(0.4)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.05),
                                            Color.white.opacity(0.08)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.5
                                )
                        )
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MorphingOrbView: View {
    let isListening: Bool
    let audioLevel: CGFloat
    let size: OrbSize
    
    enum OrbSize {
        case small, large
        
        var diameter: CGFloat {
            switch self {
            case .small: return 60
            case .large: return 180
            }
        }
        
        var blurRadius: CGFloat {
            switch self {
            case .small: return 12
            case .large: return 20
            }
        }
    }
    
    @State private var rotation: Double = 0
    @State private var blob1: CGFloat = 0
    @State private var blob2: CGFloat = 0
    @State private var blob3: CGFloat = 0
    
    var body: some View {
        ZStack {

            if size == .large {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.purple.opacity(0.3),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 40,
                            endRadius: 120
                        )
                    )
                    .blur(radius: 30)
                    .scaleEffect(isListening ? 1.2 + (audioLevel * 0.3) : 1.0)
                    .animation(.easeInOut(duration: 0.2), value: audioLevel)
            }
            

            BlobShape(
                blob1: blob1 + (isListening ? audioLevel * 25 : 0),
                blob2: blob2 + (isListening ? audioLevel * 20 : 0),
                blob3: blob3 + (isListening ? audioLevel * 18 : 0)
            )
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
            .frame(width: size.diameter, height: size.diameter)
            .blur(radius: size.blurRadius)
            .scaleEffect(isListening ? 1.0 + (audioLevel * 0.25) : 0.95)
            .animation(.easeInOut(duration: 0.15), value: audioLevel)
            

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.7),
                            Color.purple.opacity(0.5),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: size.diameter / 2
                    )
                )
                .frame(width: size.diameter * 0.85, height: size.diameter * 0.85)
                .blur(radius: size.blurRadius * 0.7)
                .scaleEffect(isListening ? 0.9 + (audioLevel * 0.2) : 0.8)
                .animation(.easeInOut(duration: 0.15), value: audioLevel)
        }
        .onAppear {
            startAnimations()
        }
        .onChange(of: isListening) { listening in
            updateAnimationSpeed(listening: listening)
        }
    }
    
    private func startAnimations() {
        withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
            rotation = 360
        }
        
        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
            blob1 = 20
        }
        withAnimation(.easeInOut(duration: 2.5).delay(0.3).repeatForever(autoreverses: true)) {
            blob2 = 15
        }
        withAnimation(.easeInOut(duration: 2.8).delay(0.6).repeatForever(autoreverses: true)) {
            blob3 = 18
        }
    }
    
    private func updateAnimationSpeed(listening: Bool) {
        if listening {
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                rotation = rotation + 360
            }
        } else {
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                rotation = rotation + 360
            }
        }
    }
}


struct BlobShape: Shape {
    var blob1: CGFloat
    var blob2: CGFloat
    var blob3: CGFloat
    
    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(blob1, AnimatablePair(blob2, blob3)) }
        set {
            blob1 = newValue.first
            blob2 = newValue.second.first
            blob3 = newValue.second.second
        }
    }
    
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        
        return Path { path in
            path.move(to: CGPoint(x: width * 0.5, y: 0))
            
            path.addCurve(
                to: CGPoint(x: width, y: height * 0.5),
                control1: CGPoint(x: width * 0.8 + blob1, y: height * 0.1),
                control2: CGPoint(x: width * 0.9, y: height * 0.3 + blob2)
            )
            
            path.addCurve(
                to: CGPoint(x: width * 0.5, y: height),
                control1: CGPoint(x: width * 0.9, y: height * 0.7 - blob3),
                control2: CGPoint(x: width * 0.8 - blob1, y: height * 0.9)
            )
            
            path.addCurve(
                to: CGPoint(x: 0, y: height * 0.5),
                control1: CGPoint(x: width * 0.2 + blob2, y: height * 0.9),
                control2: CGPoint(x: width * 0.1, y: height * 0.7 + blob3)
            )
            
            path.addCurve(
                to: CGPoint(x: width * 0.5, y: 0),
                control1: CGPoint(x: width * 0.1, y: height * 0.3 - blob1),
                control2: CGPoint(x: width * 0.2 - blob2, y: height * 0.1)
            )
        }
    }
}


struct ParticlesView: View {
    @State private var particles: [Particle] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { particle in
                    Circle()
                        .fill(Color.white)
                        .frame(width: particle.size, height: particle.size)
                        .position(particle.position)
                        .opacity(particle.opacity)
                }
            }
            .onAppear {
                generateParticles(in: geometry.size)
            }
        }
    }
    
    private func generateParticles(in size: CGSize) {
        particles = (0..<50).map { _ in
            Particle(
                position: CGPoint(
                    x: CGFloat.random(in: 0...size.width),
                    y: CGFloat.random(in: 0...size.height)
                ),
                size: CGFloat.random(in: 1...2),
                opacity: Double.random(in: 0.1...0.5)
            )
        }
    }
}

struct Particle: Identifiable {
    let id = UUID()
    let position: CGPoint
    let size: CGFloat
    let opacity: Double
}

#Preview {
    HomeView()
}
