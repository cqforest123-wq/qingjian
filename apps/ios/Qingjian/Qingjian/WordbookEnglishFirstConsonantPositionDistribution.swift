//! 生词本英文单词首个辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishFirstConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = ["第 1 位", "第 2 位", "第 3 位", "第 4 位", "第 5 位+", "无辅音"]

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
        invalidPercentage = words.isEmpty ? nil : Double(counts.invalid) / Double(words.count) * 100
        rows = Self.labels.indices.map { index in
            Row(label: Self.labels[index], count: counts.buckets[index], percentage: words.isEmpty ? nil : Double(counts.buckets[index]) / Double(words.count) * 100)
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : Self.labels[counts.buckets.firstIndex(of: maximum)!]
    }

    private static func firstConsonantBucket(in word: String) -> Int? {
        var position = 0
        for scalar in word.unicodeScalars {
            let value = scalar.value
            let letter: UInt32
            if (0x41...0x5A).contains(value) {
                letter = value + 0x20
            } else if (0x61...0x7A).contains(value) {
                letter = value
            } else {
                continue
            }
            position += 1
            // y 算辅音。
            if ![0x61, 0x65, 0x69, 0x6F, 0x75].contains(letter) { return min(position, 5) - 1 }
        }
        return position == 0 ? nil : 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = firstConsonantBucket(in: word) else {
                invalid += 1
                continue
            }
            buckets[bucket] += 1
        }
        return (buckets, invalid)
    }

    var reconciles: Bool {
        let recomputed = Self.recount(words)
        return recomputed.buckets == rows.map(\.count)
            && recomputed.invalid == invalidCount
            && recomputed.buckets.reduce(0, +) + recomputed.invalid == total
    }
}
