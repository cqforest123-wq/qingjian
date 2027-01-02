//! 生词本英文单词末个七十九连辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLastNovemseptuagintupleConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let windowSize = 79
    private static let labels = [
        "倒数第 79 位起七十九连辅音",
        "倒数第 80 位起七十九连辅音",
        "倒数第 81 位起七十九连辅音",
        "倒数第 82 位起七十九连辅音",
        "倒数第 83 位+起七十九连辅音",
        "无七十九连辅音"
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

    private static func lastNovemseptuagintupleConsonantBucket(in word: String) -> Int? {
        var letterCount = 0
        var consecutive = 0
        for scalar in word.unicodeScalars.reversed() {
            let letter: UInt32
            switch scalar.value {
            case 0x41...0x5A: letter = scalar.value + 0x20
            case 0x61...0x7A: letter = scalar.value
            default: continue
            }
            letterCount += 1
            switch letter {
            case 0x61, 0x65, 0x69, 0x6F, 0x75:
                consecutive = 0
            default:
                consecutive += 1
                if consecutive == windowSize {
                    // 从词尾数到窗口起点，扣除窗口本身即为其后的字母数。
                    return min(letterCount - windowSize, 4)
                }
            }
        }
        return letterCount == 0 ? nil : 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = lastNovemseptuagintupleConsonantBucket(in: word) else {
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
