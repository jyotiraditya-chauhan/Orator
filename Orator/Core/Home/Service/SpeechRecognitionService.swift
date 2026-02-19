import Foundation
import Speech
import AVFoundation
import Combine

class SpeechRecognitionService: ObservableObject {
    @Published var transcribedText: String = ""
    @Published var isAuthorized: Bool = false
    @Published var isRecording: Bool = false
    @Published var isSpeaking: Bool = false
    
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine: AVAudioEngine?
    
    private var silenceTimer: Timer?
    private var lastSpeechTime: Date?
    private let silenceThreshold: TimeInterval = 1.5
    private let speechThreshold: Float = 0.02
    
    init() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        audioEngine = AVAudioEngine()
    }
    
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { authStatus in
            DispatchQueue.main.async {
                switch authStatus {
                case .authorized:
                    self.isAuthorized = true
                    completion(true)
                case .denied, .restricted, .notDetermined:
                    self.isAuthorized = false
                    completion(false)
                @unknown default:
                    self.isAuthorized = false
                    completion(false)
                }
            }
        }
    }
    
    func startRecording(audioLevelCallback: @escaping (Float) -> Void, onSilenceDetected: @escaping (String) -> Void) throws {
        recognitionTask?.cancel()
        recognitionTask = nil
        
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        
        guard let recognitionRequest = recognitionRequest else {
            throw NSError(domain: "SpeechRecognitionService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unable to create recognition request"])
        }
        
        recognitionRequest.shouldReportPartialResults = true
        
        guard let audioEngine = audioEngine else {
            throw NSError(domain: "SpeechRecognitionService", code: -2, userInfo: [NSLocalizedDescriptionKey: "Audio engine not available"])
        }
        
        let inputNode = audioEngine.inputNode
        
        transcribedText = ""
        isSpeaking = false
        lastSpeechTime = nil
        
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            
            if let result = result {
                let newText = result.bestTranscription.formattedString
                
                DispatchQueue.main.async {
                    self.transcribedText = newText
                    
                    if !newText.isEmpty {
                        self.lastSpeechTime = Date()
                        self.isSpeaking = true
                    }
                }
            }
            
            if error != nil || result?.isFinal == true {
                self.handleSpeechEnded(onSilenceDetected: onSilenceDetected)
            }
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            
            recognitionRequest.append(buffer)
            
            guard let channelData = buffer.floatChannelData else { return }
            let channelDataValue = channelData.pointee
            let channelDataValueArray = stride(from: 0, to: Int(buffer.frameLength), by: buffer.stride)
                .map { channelDataValue[$0] }
            
            let rms = sqrt(channelDataValueArray.map { $0 * $0 }.reduce(0, +) / Float(buffer.frameLength))
            let avgPower = 20 * log10(rms)
            let normalizedLevel = max(0, (avgPower + 50) / 50)
            
            audioLevelCallback(normalizedLevel)
            
            if normalizedLevel > self.speechThreshold {
                DispatchQueue.main.async {
                    self.lastSpeechTime = Date()
                    self.isSpeaking = true
                }
            }
        }
        
        audioEngine.prepare()
        try audioEngine.start()
        
        isRecording = true
        
        startSilenceDetection(onSilenceDetected: onSilenceDetected)
    }
    
    private func startSilenceDetection(onSilenceDetected: @escaping (String) -> Void) {
        silenceTimer?.invalidate()
        
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            if let lastSpeech = self.lastSpeechTime,
               Date().timeIntervalSince(lastSpeech) > self.silenceThreshold,
               self.isSpeaking,
               !self.transcribedText.isEmpty {
                
                DispatchQueue.main.async {
                    self.isSpeaking = false
                    let finalText = self.transcribedText
                    self.transcribedText = ""
                    
                    onSilenceDetected(finalText)
                }
                
                self.lastSpeechTime = nil
            }
        }
    }
    
    private func handleSpeechEnded(onSilenceDetected: @escaping (String) -> Void) {
        if !transcribedText.isEmpty {
            let finalText = transcribedText
            DispatchQueue.main.async {
                self.isSpeaking = false
                self.transcribedText = ""
                onSilenceDetected(finalText)
            }
        }
    }
    
    func stopRecording() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        
        audioEngine?.stop()
        recognitionRequest?.endAudio()
        
        if let inputNode = audioEngine?.inputNode {
            inputNode.removeTap(onBus: 0)
        }
        
        isRecording = false
        isSpeaking = false
        lastSpeechTime = nil
    }
    
    func clearTranscription() {
        transcribedText = ""
    }
}
