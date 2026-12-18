import Foundation

/// Capped in-memory FIFO history of captured HTTP exchanges (newest first).
public struct RequestHistoryStore: Sendable {
    public let capacity: Int
    public private(set) var entries: [NetworkResponse] = []

    public init(capacity: Int = 50) {
        self.capacity = max(1, capacity)
    }

    public mutating func record(_ response: NetworkResponse) {
        entries.insert(response, at: 0)
        if entries.count > capacity {
            entries.removeLast(entries.count - capacity)
        }
    }

    public mutating func clear() {
        entries.removeAll()
    }
}
