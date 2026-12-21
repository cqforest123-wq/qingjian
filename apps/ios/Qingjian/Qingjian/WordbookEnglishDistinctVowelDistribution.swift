//! 生词本英文单词中不同元音种类数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishDistinctVowelDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double

        var id: String { label }
    }

    let rows: [Row]
    let total: Int
    let anomalyCount: Int
    let anomalyPercentage: Double
    let emptyCount: Int
    let emptyPercentage: Double

    init(words: [String]) {
        let entryTotal = words.count
        var counts = Array(repeating: 0, count: 6)
        var invalidCount = 0
        var blankCount = 0

        for word in words {
            if word.isEmpty {
                blankCount += 1
                continue
            }

            var letterCount = 0
            var vowels: Set<UInt32> = []
            for scalar in word.unicodeScalars {
                let value = scalar.value
                if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                    letterCount += 1
                    let lowercaseValue = value | 0x20
                    if "aeiou".unicodeScalars.contains(where: { $0.value == lowercaseValue }) {
                        vowels.insert(lowercaseValue)
                    }
                }
            }

            guard letterCount > 0 else {
                invalidCount += 1
                continue
            }

            counts[vowels.count] += 1
        }

        let labels = ["0 种", "1 种", "2 种", "3 种", "4 种", "5 种"]
        rows = counts.indices.map { index in
            Row(
                label: labels[index],
                count: counts[index],
                percentage: entryTotal == 0 ? 0 : Double(counts[index]) / Double(entryTotal) * 100
            )
        }
        total = entryTotal
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
        emptyCount = blankCount
        emptyPercentage = entryTotal == 0 ? 0 : Double(blankCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool {
        rows.reduce(0) { $0 + $1.count } + anomalyCount + emptyCount == total
    }
}
