//! 生词本英文单词首个七十七连辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishFirstSeptenseptuagintupleConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = [
        "第 1 位起七十七连辅音", "第 2 位起七十七连辅音", "第 3 位起七十七连辅音",
        "第 4 位起七十七连辅音", "第 5 位+起七十七连辅音", "无七十七连辅音"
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
            let count = counts.buckets[index]
            let percentage: Double? = words.isEmpty ? nil : Double(count) / Double(words.count) * 100
            return Row(label: Self.labels[index], count: count, percentage: percentage)
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : counts.buckets.firstIndex(of: maximum).map { Self.labels[$0] }
    }

    private static func firstSeptenseptuagintupleConsonantBucket(in word: String) -> Int? {
        let windowSize = 77
        var letterCount = 0
        var consecutive = 0
        for scalar in word.unicodeScalars {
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
            guard let bucket = firstSeptenseptuagintupleConsonantBucket(in: word) else {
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
