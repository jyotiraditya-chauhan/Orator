import Foundation

struct ConversationMessage: Identifiable, Codable {
    let id: UUID
    let text: String
    let isUser: Bool
    let timestamp: Date
    var isComplete: Bool
    
    init(id: UUID = UUID(), text: String, isUser: Bool, timestamp: Date = Date(), isComplete: Bool = true) {
        self.id = id
        self.text = text
        self.isUser = isUser
        self.timestamp = timestamp
        self.isComplete = isComplete
    }
}
