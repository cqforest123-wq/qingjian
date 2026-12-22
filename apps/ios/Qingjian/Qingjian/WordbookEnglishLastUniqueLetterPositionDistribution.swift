//! 生词本英文单词末个不重复字母位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLastUniqueLetterPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = ["倒数第 1 位末次不重复", "倒数第 2 位末次不重复", "倒数第 3 位末次不重复", "倒数第 4 位末次不重复", "倒数第 5 位+末次不重复", "无不重复字母"]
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

    private static func lastUniqueLetterBucket(in word: String) -> Int? {
        let letters = word.unicodeScalars.compactMap { scalar -> UInt32? in
            let value = scalar.value
            if (0x41...0x5A).contains(value) { return value + 0x20 }
            if (0x61...0x7A).contains(value) { return value }
            return nil
        }
        guard !letters.isEmpty else { return nil }
        var frequency: [UInt32: Int] = [:]
        for letter in letters { frequency[letter, default: 0] += 1 }
        for (offset, letter) in letters.reversed().enumerated() where frequency[letter] == 1 {
            return min(offset, 4)
        }
        return 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = lastUniqueLetterBucket(in: word) else { invalid += 1; continue }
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
