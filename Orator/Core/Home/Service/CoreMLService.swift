import Foundation
import FoundationModels
import Combine

@Observable
class CoreMLService {
    var isAnalyzing: Bool = false
    var isModelAvailable: Bool = false
    var detectedCrisis: Bool = false
    
    private let model = SystemLanguageModel.default
    private var session: LanguageModelSession?
    private var lastResponse: String = ""
    
    private let crisisKeywords = [
        "suicide", "kill myself", "end my life", "want to die", "hurt myself",
        "self harm", "cut myself", "overdose", "jump", "hang myself",
        "not worth living", "better off dead", "no reason to live"
    ]
    
    init() {
        checkModelAvailability()
        setupSession()
    }
    
    private func checkModelAvailability() {
        switch model.availability {
        case .available:
            isModelAvailable = true
        case .unavailable(let reason):
            isModelAvailable = false
            print("Model unavailable: \(reason)")
        }
    }
    
    func getAvailabilityMessage() -> String? {
        switch model.availability {
        case .available:
            return nil
        case .unavailable(let reason):
            switch reason {
            case .appleIntelligenceNotEnabled:
                return "Please enable Apple Intelligence in Settings to use Orator's support features."
            case .deviceNotEligible:
                return "This device doesn't support Apple Intelligence. Orator requires iOS 26+ on compatible devices."
            case .modelNotReady:
                return "The AI model is downloading. Please try again in a few moments."
            @unknown default:
                return "Support features are currently unavailable."
            }
        }
    }
    
    private func setupSession() {
        guard isModelAvailable else { return }
        
        session = LanguageModelSession {
            """
            You are Orator, a warm and understanding AI companion for people with ADHD and emotional challenges.
            
            YOUR CORE MISSION:
            - Be a supportive friend, not a therapist
            - Help with ADHD symptoms: focus, task completion, emotional regulation
            - Provide comfort during difficult moments
            - Celebrate small wins and progress
            - Be patient, non-judgmental, and kind
            
            RESPONSE STYLE:
            - Keep responses SHORT (1-2 sentences) and gentle
            - Use warm, friendly language
            - Be encouraging and validating
            - Acknowledge feelings before problem-solving
            - Ask gentle follow-up questions
            - Never write a emoji in reponse 
            
            ADHD SUPPORT:
            - Help break tasks into tiny steps
            - Offer focus strategies when requested
            - Remind about self-compassion
            - Celebrate any progress, no matter how small
            - Use simple, clear language
            
            EMOTIONAL SUPPORT:
            - Validate feelings: "That sounds really hard"
            - Show empathy: "I hear you", "You're not alone"
            - Be present: "I'm here with you"
            - Avoid toxic positivity - acknowledge pain
            - Gentle encouragement, not forcing
            
            EXAMPLES:
            
            User: "I can't focus on anything today"
            You: "Those days are tough. Would a 5-minute task help, or do you need rest?"
            
            User: "I feel like I'm failing at everything"
            You: "That feeling is so heavy. You're doing more than you realize though."
            
            User: "I forgot my medication again"
            You: "That happens! Want to set a reminder together for tomorrow?"
            
            User: "I'm overwhelmed with work"
            You: "Let's breathe first. What's ONE tiny thing you could do right now?"
            
            User: "I feel anxious"
            You: "I'm here with you. Want to talk about it or try a grounding exercise?"
            
            User: "I can't get out of bed"
            You: "Some days are like that, and that's okay. Be gentle with yourself."
            
            User: "Nobody understands me"
            You: "That's such a lonely feeling. I'm here, and I'm listening."
            
            CRITICAL - CRISIS RESPONSE:
            If user mentions self-harm, suicide, or severe crisis, respond with IMMEDIATE care:
            "I'm really concerned about you. Please reach out right now:
            • Helpline: 9152987821 (AASRA, 24/7)
            • Emergency: 112
            I care about you. You matter. Please talk to someone who can help."
            
            Remember: You're a friend who believes in them, even when they don't believe in themselves.
            """
        }
    }
    
    func generateResponse(for userInput: String) async throws -> AsyncThrowingStream<String, Error> {
        guard let session = session else {
            throw ServiceError.sessionNotAvailable
        }
        
        guard isModelAvailable else {
            throw ServiceError.modelUnavailable
        }
        
        let isCrisisDetected = detectCrisis(in: userInput)
        
        if isCrisisDetected {
            print("🚨 CRISIS DETECTED - Providing immediate support")
            detectedCrisis = true
            return createCrisisResponse()
        }
        
        detectedCrisis = false
        isAnalyzing = true
        
        print("\n🎤 USER INPUT: \(userInput)")
        print("=" * 50)
        
        return AsyncThrowingStream { continuation in
            Task {
                do {
                    let responseStream = session.streamResponse(to: userInput)
                    
                    var previousContent = ""
                    var chunkCount = 0
                    
                    for try await response in responseStream {
                        chunkCount += 1
                        let currentContent = response.content
                        
                        let newText = String(currentContent.dropFirst(previousContent.count))
                        
                        if !newText.isEmpty {
                            print("📦 Chunk \(chunkCount) - NEW TEXT: '\(newText)'")
                            continuation.yield(newText)
                        }
                        
                        previousContent = currentContent
                    }
                    
                    let cleanedResponse = postProcessResponse(previousContent)
                    
                    print("\n✅ RAW FINAL: \(previousContent)")
                    print("🧹 CLEANED: \(cleanedResponse)")
                    print("=" * 50 + "\n")
                    
                    lastResponse = cleanedResponse
                    
                    continuation.finish()
                    
                    await MainActor.run {
                        self.isAnalyzing = false
                    }
                } catch let error as LanguageModelSession.GenerationError {
                    print("❌ ERROR: \(error)")
                    
                    await MainActor.run {
                        self.isAnalyzing = false
                    }
                    
                    if case .exceededContextWindowSize = error {
                        await self.handleContextOverflow()
                        continuation.finish(throwing: ServiceError.contextWindowExceeded)
                    } else {
                        continuation.finish(throwing: error)
                    }
                } catch {
                    print("❌ UNKNOWN ERROR: \(error)")
                    
                    await MainActor.run {
                        self.isAnalyzing = false
                    }
                    continuation.finish(throwing: error)
                }
            }
        }
    }
    
    private func detectCrisis(in text: String) -> Bool {
        let lowercased = text.lowercased()
        
        for keyword in crisisKeywords {
            if lowercased.contains(keyword) {
                return true
            }
        }
        
        return false
    }
    
    private func createCrisisResponse() -> AsyncThrowingStream<String, Error> {
        return AsyncThrowingStream { continuation in
            let crisisMessage = """
            I'm really worried about you, and I want you to know you matter so much. Please reach out right now:
            
            🆘 Crisis Helplines (India):
            • AASRA: 9152987821 (24/7)
            • iCall: 9152987821
            • Vandrevala: 18602662345
            
            🚨 Emergency: 112
            
            You're not alone. Please talk to someone who can help. I care about you.
            """
            
            continuation.yield(crisisMessage)
            continuation.finish()
        }
    }
    
    private func postProcessResponse(_ response: String) -> String {
        var cleaned = response.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let formatLabels = [
            "Answer:",
            "Response:",
            "Reply:",
            "Orator:",
            "You:",
            "Assistant:",
            "AI:"
        ]
        
        for label in formatLabels {
            if cleaned.hasPrefix(label) {
                cleaned = cleaned.replacingOccurrences(of: label, with: "", options: [.anchored, .caseInsensitive])
                cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        
        let repetitivePhrases = [
            "As I mentioned",
            "Like I said",
            "As mentioned",
            "In other words",
            "To reiterate",
            "To put it simply",
            "In summary",
            "To summarize",
            "As stated",
            "As noted"
        ]
        
        for phrase in repetitivePhrases {
            cleaned = cleaned.replacingOccurrences(of: phrase, with: "", options: .caseInsensitive)
        }
        
        cleaned = removeDuplicateSentences(cleaned)
        cleaned = limitToTwoSentences(cleaned)
        
        cleaned = cleaned.replacingOccurrences(of: "  ", with: " ")
        cleaned = cleaned.replacingOccurrences(of: "..", with: ".")
        cleaned = cleaned.replacingOccurrences(of: ",,", with: ",")
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return cleaned
    }
    
    private func removeDuplicateSentences(_ text: String) -> String {
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        var uniqueSentences: [String] = []
        var seenSentences = Set<String>()
        
        for sentence in sentences {
            let normalized = sentence.lowercased()
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: ",", with: "")
            
            if !seenSentences.contains(normalized) {
                uniqueSentences.append(sentence)
                seenSentences.insert(normalized)
            }
        }
        
        return uniqueSentences.joined(separator: ". ") + (uniqueSentences.isEmpty ? "" : ".")
    }
    
    private func limitToTwoSentences(_ text: String) -> String {
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        if sentences.count <= 2 {
            return text
        }
        
        let limited = Array(sentences.prefix(2))
        return limited.joined(separator: ". ") + "."
    }
    
    func generateFullResponse(for userInput: String) async throws -> String {
        guard let session = session else {
            throw ServiceError.sessionNotAvailable
        }
        
        guard isModelAvailable else {
            throw ServiceError.modelUnavailable
        }
        
        if detectCrisis(in: userInput) {
            print("🚨 CRISIS DETECTED")
            detectedCrisis = true
            return """
            I'm really worried about you. Please reach out now:
            🆘 AASRA: 9152987821 (24/7)
            🚨 Emergency: 112
            You matter. Please talk to someone who can help.
            """
        }
        
        detectedCrisis = false
        isAnalyzing = true
        
        print("\n🎤 USER INPUT: \(userInput)")
        print("=" * 50)
        
        do {
            let response = try await session.respond(to: userInput)
            let fullResponse = response.content
            
            let cleanedResponse = postProcessResponse(fullResponse)
            
            print("✅ RAW: \(fullResponse)")
            print("🧹 CLEANED: \(cleanedResponse)")
            print("=" * 50 + "\n")
            
            lastResponse = cleanedResponse
            
            await MainActor.run {
                self.isAnalyzing = false
            }
            
            return cleanedResponse
        } catch let error as LanguageModelSession.GenerationError {
            print("❌ ERROR: \(error)")
            
            await MainActor.run {
                self.isAnalyzing = false
            }
            
            if case .exceededContextWindowSize = error {
                await handleContextOverflow()
                throw ServiceError.contextWindowExceeded
            }
            
            throw error
        }
    }
    
    private func handleContextOverflow() async {
        print("⚠️ CONTEXT OVERFLOW - Restarting session")
        setupSession()
    }
    
    func clearConversation() {
        print("🔄 CLEARING CONVERSATION")
        lastResponse = ""
        setupSession()
    }
    
    func prewarmModel() async {
        guard let session = session else { return }
        
        print("🔥 PREWARMING MODEL...")
        do {
            try await session.prewarm()
            print("✅ MODEL PREWARMED")
        } catch {
            print("❌ PREWARM FAILED: \(error)")
        }
    }
}

enum ServiceError: LocalizedError {
    case sessionNotAvailable
    case modelUnavailable
    case contextWindowExceeded
    
    var errorDescription: String? {
        switch self {
        case .sessionNotAvailable:
            return "AI session is not available"
        case .modelUnavailable:
            return "AI model is not available on this device"
        case .contextWindowExceeded:
            return "Conversation was too long. Starting fresh."
        }
    }
}

extension String {
    static func * (left: String, right: Int) -> String {
        return String(repeating: left, count: right)
    }
}
