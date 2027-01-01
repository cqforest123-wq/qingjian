//! 生词本英文单词末个七十五连辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLastQuinquaseptuagintupleConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let windowSize = 75
    private static let vowels: Set<UInt32> = [0x61, 0x65, 0x69, 0x6F, 0x75]
    private static let labels = [
        "倒数第 75 位起七十五连辅音",
        "倒数第 76 位起七十五连辅音",
        "倒数第 77 位起七十五连辅音",
        "倒数第 78 位起七十五连辅音",
        "倒数第 79 位+起七十五连辅音",
        "无七十五连辅音"
    ]
    let rows: [Row]
    let total: Int
    let invalidCount: Int
    let invalidPercentage: Double?
    let peakLabel: String?
    private let words: [String]

    init(words: [String]) {
        func percentage(_ count: Int) -> Double? {
            words.isEmpty ? nil : Double(count) / Double(words.count) * 100
        }

        self.words = words
        let counts = Self.recount(words)
        total = words.count
        invalidCount = counts.invalid
        invalidPercentage = percentage(counts.invalid)
        rows = Self.labels.indices.map { index in
            let count = counts.buckets[index]
            return Row(label: Self.labels[index], count: count, percentage: percentage(count))
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : rows.first { $0.count == maximum }?.label
    }

    private static func lastQuinquaseptuagintupleConsonantBucket(in word: String) -> Int? {
        let letters = word.unicodeScalars.compactMap { scalar -> UInt32? in
            let value = scalar.value
            if (0x41...0x5A).contains(value) { return value + 0x20 }
            if (0x61...0x7A).contains(value) { return value }
            return nil
        }
        guard !letters.isEmpty else { return nil }
        guard letters.count >= windowSize else { return 5 }
        for index in (0...(letters.count - windowSize)).reversed() {
            let window = letters[index..<(index + windowSize)]
            if window.allSatisfy({ !vowels.contains($0) }) {
                return min(letters.count - index - windowSize, 4)
            }
        }
        return 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = lastQuinquaseptuagintupleConsonantBucket(in: word) else {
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
