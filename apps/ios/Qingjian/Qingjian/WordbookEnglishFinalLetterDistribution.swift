//! 生词本英文单词尾字母分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishFinalLetterDistribution {
    struct Row: Identifiable {
        let letter: String
        let count: Int
        let percentage: Double

        var id: String { letter }
    }

    let rows: [Row]
    let total: Int
    let anomalyCount: Int
    let anomalyPercentage: Double
    let emptyCount: Int
    let emptyPercentage: Double

    init(words: [String]) {
        let entryTotal = words.count
        var counts = Array(repeating: 0, count: 26)
        var invalidCount = 0
        var blankCount = 0

        for word in words {
            guard let last = word.unicodeScalars.last else {
                blankCount += 1
                continue
            }
            let value = last.value
            let index: Int
            if (0x41...0x5A).contains(value) {
                index = Int(value - 0x41)
            } else if (0x61...0x7A).contains(value) {
                index = Int(value - 0x61)
            } else {
                invalidCount += 1
                continue
            }
            counts[index] += 1
        }

        rows = counts.indices.map { index in
            Row(
                letter: String(UnicodeScalar(UInt8(0x61 + index))),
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
