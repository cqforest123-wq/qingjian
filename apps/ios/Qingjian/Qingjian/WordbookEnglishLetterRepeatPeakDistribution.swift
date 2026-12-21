//! 生词本英文单词字母重复峰值分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLetterRepeatPeakDistribution {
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

    init(words: [String]) {
        let entryTotal = words.count
        var counts = Array(repeating: 0, count: 4)
        var invalid = 0

        for word in words {
            var frequencies: [UInt32: Int] = [:]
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
                frequencies[letter, default: 0] += 1
            }

            guard let peak = frequencies.values.max() else {
                invalid += 1
                continue
            }
            counts[min(peak, 4) - 1] += 1
        }

        let labels = ["峰值 1", "峰值 2", "峰值 3", "峰值 4+"]
        rows = counts.indices.map { index in
            Row(
                label: labels[index],
                count: counts[index],
                percentage: entryTotal == 0 ? nil : Double(counts[index]) / Double(entryTotal) * 100
            )
        }
        total = entryTotal
        invalidCount = invalid
        invalidPercentage = entryTotal == 0 ? nil : Double(invalid) / Double(entryTotal) * 100

        // 并列时取较小峰值档，保证主峰结果稳定且可解释。
        let maximumCount = counts.max() ?? 0
        peakLabel = maximumCount == 0 ? nil : labels[counts.firstIndex(of: maximumCount)!]
    }

    var reconciles: Bool {
        rows.reduce(0) { $0 + $1.count } + invalidCount == total
    }
}
