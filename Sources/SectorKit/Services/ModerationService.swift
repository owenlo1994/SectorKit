import Foundation

enum ModerationService {
    static let blockedKeywords: [String] = [
        "confidential sop",
        "internal manual",
        "company manual",
        "security code",
        "cockpit door code",
        "hate_slur_test",
        "kill yourself",
        "threaten_crew",
        "doxx"
    ]

    static func validateContent(
        _ text: String,
        authorID: String,
        suspendedAuthorIDs: Set<String>
    ) throws {
        if suspendedAuthorIDs.contains(authorID) {
            throw ModerationViolation.authorSuspended
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ModerationViolation.emptyContent
        }

        let lowered = trimmed.lowercased()
        for keyword in blockedKeywords where lowered.contains(keyword) {
            throw ModerationViolation.blockedKeyword(keyword)
        }

        if containsPII(trimmed) {
            throw ModerationViolation.piiDetected
        }
    }

    private static func containsPII(_ text: String) -> Bool {
        let emailPattern = #"[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#
        if let regex = try? NSRegularExpression(pattern: emailPattern),
           regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
            return true
        }
        let phonePattern = #"(?:\+\d{1,3}[-.\s]?)?\(?\d{3,4}\)?[-.\s]?\d{3,4}[-.\s]?\d{3,4}"#
        if let regex = try? NSRegularExpression(pattern: phonePattern),
           regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
            return true
        }
        return false
    }
}
