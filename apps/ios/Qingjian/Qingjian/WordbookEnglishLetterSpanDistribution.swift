//! 生词本英文单词字母跨度分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLetterSpanDistribution {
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

            var minimum = 26
            var maximum = -1
            for scalar in word.unicodeScalars {
                let value = scalar.value
                if (0x41...0x5A).contains(value) {
                    let index = Int(value - 0x41)
                    minimum = min(minimum, index)
                    maximum = max(maximum, index)
                } else if (0x61...0x7A).contains(value) {
                    let index = Int(value - 0x61)
                    minimum = min(minimum, index)
                    maximum = max(maximum, index)
                }
            }

            guard maximum >= 0 else {
                invalidCount += 1
                continue
            }

            let span = maximum - minimum
            let bucket: Int
            switch span {
            case 0: bucket = 0
            case 1...5: bucket = 1
            case 6...10: bucket = 2
            case 11...15: bucket = 3
            case 16...20: bucket = 4
            default: bucket = 5
            }
            counts[bucket] += 1
        }

        let labels = ["跨度 0", "跨度 1-5", "跨度 6-10", "跨度 11-15", "跨度 16-20", "跨度 21-25"]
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
