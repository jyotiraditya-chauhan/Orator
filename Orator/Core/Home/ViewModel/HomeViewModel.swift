import SwiftUI
import AVFoundation
import Combine

@MainActor
class HomeViewModel: ObservableObject {
    @Published var audioLevel: CGFloat = 0.0
    @Published var showPermissionAlert = false
    @Published var isRecording = false
    @Published var transcribedText: String = ""
    @Published var conversationHistory: [ConversationMessage] = []
    @Published var isProcessing: Bool = false
    @Published var showModelUnavailableAlert = false
    @Published var modelUnavailableMessage = ""
    @Published var isContinuousMode: Bool = false
    @Published var isSpeaking: Bool = false
    
    private let speechService = SpeechRecognitionService()
    private let coreMLService = CoreMLService()
    private let ttsService = TextToSpeechService()
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        speechService.$transcribedText
            .receive(on: DispatchQueue.main)
            .assign(to: &$transcribedText)
        
        ttsService.$isSpeaking
            .receive(on: DispatchQueue.main)
            .sink { [weak self] speaking in
                self?.isSpeaking = speaking
                
                if !speaking && self?.isContinuousMode == true && self?.isRecording == false {
                    self?.resumeListeningAfterSpeaking()
                }
            }
            .store(in: &cancellables)
        
        checkModelAvailability()
        
        Task {
            await coreMLService.prewarmModel()
        }
    }
    
    private func checkModelAvailability() {
        if !coreMLService.isModelAvailable {
            if let message = coreMLService.getAvailabilityMessage() {
                modelUnavailableMessage = message
            }
        }
    }
    
    func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        guard coreMLService.isModelAvailable else {
            showModelUnavailableAlert = true
            completion(false)
            return
        }
        
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            if granted {
                self.speechService.requestAuthorization { authorized in
                    DispatchQueue.main.async {
                        if authorized {
                            completion(true)
                        } else {
                            self.showPermissionAlert = true
                            completion(false)
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.showPermissionAlert = true
                    completion(false)
                }
            }
        }
    }
    
    func openSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
    
    func startContinuousMode() {
        isContinuousMode = true
        startListening()
    }
    
    func stopContinuousMode() {
        isContinuousMode = false
        stopListening()
        ttsService.stopSpeaking()
    }
    
    func startListening() {
        do {
            try speechService.startRecording(
                audioLevelCallback: { [weak self] level in
                    DispatchQueue.main.async {
                        withAnimation(.easeInOut(duration: 0.1)) {
                            self?.audioLevel = CGFloat(level)
                        }
                        
                        if level > 0.05 && self?.isSpeaking == true {
                            self?.handleUserInterruption()
                        }
                    }
                },
                onSilenceDetected: { [weak self] finalText in
                    self?.handleUserUtterance(finalText)
                }
            )
            isRecording = true
        } catch {
            print("Failed to start recording: \(error.localizedDescription)")
        }
    }
    
    func stopListening() {
        speechService.stopRecording()
        isRecording = false
        
        withAnimation(.easeOut(duration: 0.5)) {
            audioLevel = 0.0
        }
    }
    
    private func handleUserInterruption() {
        print("🚨 USER INTERRUPTED - Stopping AI speech")
        
        ttsService.stopSpeaking()
        isSpeaking = false
    }
    
    private func handleUserUtterance(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            if isContinuousMode && !isRecording {
                resumeListeningAfterSpeaking()
            }
            return
        }
        
        print("✅ USER FINISHED SPEAKING: \(text)")
        
        if isRecording {
            stopListening()
        }
        
        processTranscription(text)
    }
    
    private func resumeListeningAfterSpeaking() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self,
                  self.isContinuousMode,
                  !self.isRecording,
                  !self.isProcessing else {
                return
            }
            
            print("🔄 RESUMING LISTENING...")
            self.startListening()
        }
    }
    
    private func processTranscription(_ userText: String) {
        let userMessage = ConversationMessage(
            text: userText,
            isUser: true
        )
        conversationHistory.append(userMessage)
        
        transcribedText = ""
        isProcessing = true
        
        let aiMessageId = UUID()
        let aiMessage = ConversationMessage(
            id: aiMessageId,
            text: "",
            isUser: false,
            isComplete: false
        )
        conversationHistory.append(aiMessage)
        
        Task {
            do {
                let stream = try await coreMLService.generateResponse(for: userText)
                var fullResponse = ""
                var lastUpdateTime = Date()
                
                for try await chunk in stream {
                    fullResponse += chunk
                    
                    if Date().timeIntervalSince(lastUpdateTime) > 0.1 {
                        if let index = conversationHistory.firstIndex(where: { $0.id == aiMessageId }) {
                            conversationHistory[index] = ConversationMessage(
                                id: aiMessageId,
                                text: fullResponse,
                                isUser: false,
                                isComplete: false
                            )
                        }
                        lastUpdateTime = Date()
                    }
                }
                
                if let index = conversationHistory.firstIndex(where: { $0.id == aiMessageId }) {
                    conversationHistory[index] = ConversationMessage(
                        id: aiMessageId,
                        text: fullResponse,
                        isUser: false,
                        isComplete: true
                    )
                }
                
                isProcessing = false
                
                if !fullResponse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ttsService.speak(fullResponse, rate: 0.45, pitch: 1.12, volume: 0.85)
                }
                
            } catch {
                isProcessing = false
                print("❌ PROCESSING ERROR: \(error.localizedDescription)")
                
                let errorMessage = ConversationMessage(
                    id: aiMessageId,
                    text: "Sorry, I had trouble responding. Could you try again?",
                    isUser: false,
                    isComplete: true
                )
                
                if let index = conversationHistory.firstIndex(where: { $0.id == aiMessageId }) {
                    conversationHistory[index] = errorMessage
                }
                
                if isContinuousMode {
                    resumeListeningAfterSpeaking()
                }
            }
        }
    }
    
    func clearConversation() {
        conversationHistory.removeAll()
        ttsService.stopSpeaking()
        coreMLService.clearConversation()
    }
}
