import Foundation
import AVFoundation
import Combine

class TextToSpeechService: NSObject, ObservableObject {
    @Published var isSpeaking: Bool = false
    
    private let synthesizer: AVSpeechSynthesizer
    private var currentUtterance: AVSpeechUtterance?
    
    override init() {
        synthesizer = AVSpeechSynthesizer()
        super.init()
        synthesizer.delegate = self
    }
    
    func speak(_ text: String, rate: Float = 0.47, pitch: Float = 1.1, volume: Float = 0.9) {
        if isSpeaking {
            stopSpeaking()
        }
        
        let processedText = addNaturalPauses(text)
        
        let utterance = AVSpeechUtterance(string: processedText)
        
        if let voice = getBestVoice() {
            utterance.voice = voice
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        }
        
        utterance.rate = rate
        utterance.pitchMultiplier = pitch
        utterance.volume = volume
        utterance.preUtteranceDelay = 0.1
        utterance.postUtteranceDelay = 0.1
        
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try audioSession.setActive(true)
        } catch {
            print("Failed to configure audio session: \(error)")
        }
        
        currentUtterance = utterance
        synthesizer.speak(utterance)
        isSpeaking = true
    }
    
    private func getBestVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        
        let preferredVoiceIdentifiers = [
            "com.apple.voice.premium.en-US.Zoe",
            "com.apple.voice.premium.en-US.Samantha",
            "com.apple.voice.enhanced.en-US.Samantha",
            "com.apple.voice.compact.en-US.Samantha",
            "com.apple.ttsbundle.siri_female_en-US_compact"
        ]
        
        for identifier in preferredVoiceIdentifiers {
            if let voice = voices.first(where: { $0.identifier == identifier }) {
                return voice
            }
        }
        
        let premiumVoice = voices.first { voice in
            voice.language == "en-US" &&
            (voice.quality == .premium || voice.quality == .enhanced)
        }
        
        if let premiumVoice = premiumVoice {
            return premiumVoice
        }
        
        return AVSpeechSynthesisVoice(language: "en-US")
    }
    
    private func addNaturalPauses(_ text: String) -> String {
        var processed = text
        
        processed = processed.replacingOccurrences(of: ". ", with: ".\u{200B} ")
        processed = processed.replacingOccurrences(of: "? ", with: "?\u{200B} ")
        processed = processed.replacingOccurrences(of: "! ", with: "!\u{200B} ")
        processed = processed.replacingOccurrences(of: ", ", with: ",\u{200B} ")
        
        let emphasisPhrases = ["by the way", "just a note", "quick tip", "remember"]
        for phrase in emphasisPhrases {
            if processed.lowercased().contains(phrase) {
                break
            }
        }
        
        return processed
    }
    
    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        currentUtterance = nil
        
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    
    func pauseSpeaking() {
        if isSpeaking {
            synthesizer.pauseSpeaking(at: .word)
        }
    }
    
    func resumeSpeaking() {
        synthesizer.continueSpeaking()
    }
}

extension TextToSpeechService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = true
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.currentUtterance = nil
            
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.currentUtterance = nil
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
    }
}
