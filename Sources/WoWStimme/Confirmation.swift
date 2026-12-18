import Foundation

struct Confirmation {
    enum Result { case waiting, confirmed, tooLong, expired }
    let deadline: TimeInterval
    private var downAt: TimeInterval?

    init(now: TimeInterval) { deadline = now + 30 }

    mutating func update(down: Bool, now: TimeInterval) -> Result {
        guard now < deadline else { return .expired }
        if down {
            if downAt == nil { downAt = now }
            return .waiting
        }
        guard let start = downAt else { return .waiting }
        downAt = nil
        return now - start <= 0.6 ? .confirmed : .tooLong
    }
}
