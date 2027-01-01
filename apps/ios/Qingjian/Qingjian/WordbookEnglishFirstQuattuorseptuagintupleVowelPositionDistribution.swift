//! 生词本英文单词首个七十四连元音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishFirstQuattuorseptuagintupleVowelPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = [
        "第 1 位起七十四连元音", "第 2 位起七十四连元音", "第 3 位起七十四连元音",
        "第 4 位起七十四连元音", "第 5 位+起七十四连元音", "无七十四连元音"
    ]
    let rows: [Row]
    let total: Int
    let invalidCount: Int
    let invalidPercentage: Double?
    let peakLabel: String?
    private let words: [String]

    init(words: [String]) {
        self.words = words
        let counts = Self.recount(words)
        total = words.count
        invalidCount = counts.invalid
        func percentage(_ count: Int) -> Double? {
            words.isEmpty ? nil : Double(count) / Double(words.count) * 100
        }
        invalidPercentage = percentage(counts.invalid)
        rows = Self.labels.indices.map { index in
            let count = counts.buckets[index]
            return Row(label: Self.labels[index], count: count, percentage: percentage(count))
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : rows.first { $0.count == maximum }?.label
    }

    private static func firstQuattuorseptuagintupleVowelBucket(in word: String) -> Int? {
        let windowSize = 74
        var letterCount = 0
        var consecutiveVowels = 0
        for scalar in word.unicodeScalars {
            switch scalar {
            case "a", "e", "i", "o", "u", "A", "E", "I", "O", "U":
                consecutiveVowels += 1
            case "a"..."z", "A"..."Z":
                consecutiveVowels = 0
            default:
                continue
            }
            letterCount += 1
            if consecutiveVowels == windowSize {
                return min(letterCount - windowSize, 4)
            }
        }
        return letterCount == 0 ? nil : 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = firstQuattuorseptuagintupleVowelBucket(in: word) else {
                invalid += 1
                continue
            }
            buckets[bucket] += 1
        }
        return (buckets, invalid)
    }

    var reconciles: Bool {
        let recomputed = Self.recount(words)
        return recomputed.buckets == rows.map(\.count) && recomputed.invalid == invalidCount
            && recomputed.buckets.reduce(0, +) + recomputed.invalid == total
    }
}
