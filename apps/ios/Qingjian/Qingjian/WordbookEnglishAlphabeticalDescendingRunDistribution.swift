//! 生词本英文单词字母递减段峰值分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishAlphabeticalDescendingRunDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    let rows: [Row]
    let total: Int
    let invalidCount: Int
    let invalidPercentage: Double?
    let peakLabel: String?
    private let words: [String]

    init(words: [String]) {
        self.words = words
        let entryTotal = words.count
        var counts = Array(repeating: 0, count: 4)
        var invalid = 0

        for word in words {
            guard let peak = Self.longestRun(in: word) else {
                invalid += 1
                continue
            }
            counts[min(peak, 4) - 1] += 1
        }

        let labels = ["峰值 1", "峰值 2", "峰值 3", "峰值 4+"]
        rows = counts.indices.map { index in
            Row(label: labels[index], count: counts[index], percentage: entryTotal == 0 ? nil : Double(counts[index]) / Double(entryTotal) * 100)
        }
        total = entryTotal
        invalidCount = invalid
        invalidPercentage = entryTotal == 0 ? nil : Double(invalid) / Double(entryTotal) * 100
        let maximumCount = counts.max() ?? 0
        peakLabel = maximumCount == 0 ? nil : labels[counts.firstIndex(of: maximumCount)!]
    }

    private static func longestRun(in word: String) -> Int? {
        var letters: [UInt32] = []
        for scalar in word.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) {
                letters.append(value + 0x20)
            } else if (0x61...0x7A).contains(value) {
                letters.append(value)
            }
        }
        guard let first = letters.first else { return nil }

        var current = 1
        var longest = 1
        var previous = first
        for letter in letters.dropFirst() {
            if letter < previous {
                current += 1
                longest = max(longest, current)
            } else {
                current = 1
            }
            previous = letter
        }
        return longest
    }

    var reconciles: Bool {
        var recomputedBuckets = Array(repeating: 0, count: 4)
        var recomputedInvalid = 0
        for word in words {
            guard let run = Self.longestRun(in: word) else {
                recomputedInvalid += 1
                continue
            }
            recomputedBuckets[min(run, 4) - 1] += 1
        }
        return recomputedBuckets == rows.map(\.count)
            && recomputedInvalid == invalidCount
            && recomputedBuckets.reduce(0, +) + recomputedInvalid == total
    }
}
