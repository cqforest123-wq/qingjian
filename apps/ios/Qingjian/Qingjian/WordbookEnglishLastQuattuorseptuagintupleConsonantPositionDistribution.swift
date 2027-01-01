//! 生词本英文单词末个七十四连辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLastQuattuorseptuagintupleConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = [
        "倒数第 74 位起七十四连辅音",
        "倒数第 75 位起七十四连辅音",
        "倒数第 76 位起七十四连辅音",
        "倒数第 77 位起七十四连辅音",
        "倒数第 78 位+起七十四连辅音",
        "无七十四连辅音"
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
        invalidPercentage = words.isEmpty ? nil : Double(counts.invalid) / Double(words.count) * 100
        rows = Self.labels.indices.map { index in
            Row(label: Self.labels[index], count: counts.buckets[index], percentage: words.isEmpty ? nil : Double(counts.buckets[index]) / Double(words.count) * 100)
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : Self.labels[counts.buckets.firstIndex(of: maximum)!]
    }

    private static func lastQuattuorseptuagintupleConsonantBucket(in word: String) -> Int? {
        let letters = word.unicodeScalars.compactMap { scalar -> UInt32? in
            let value = scalar.value
            if (0x41...0x5A).contains(value) { return value + 0x20 }
            if (0x61...0x7A).contains(value) { return value }
            return nil
        }
        guard !letters.isEmpty else { return nil }
        let vowels: Set<UInt32> = [0x61, 0x65, 0x69, 0x6F, 0x75]
        let windowSize = 74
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
            guard let bucket = lastQuattuorseptuagintupleConsonantBucket(in: word) else { invalid += 1; continue }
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
