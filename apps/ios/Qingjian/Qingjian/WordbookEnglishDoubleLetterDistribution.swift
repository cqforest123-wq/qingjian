//! 生词本英文相邻相同字母对分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishDoubleLetterDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["无双写", "1 处", "2 处", "3 处及以上"]

    let rows: [Row]
    let total: Int
    let validCount: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let entryTotal = entries.count
        total = entryTotal
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let pairCount = Self.doubleLetterPairCount(in: entry.english)
            guard pairCount >= 0 else {
                invalidCount += 1
                continue
            }
            counts[min(pairCount, Self.bucketNames.count - 1)] += 1
        }

        let validTotal = counts.reduce(0, +)
        validCount = validTotal
        let bucketRows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }
        rows = bucketRows
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func doubleLetterPairCount(in english: String) -> Int {
        var letterCount = 0
        var previousLetter: UInt32?
        var pairCount = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            let isUppercase = (0x41...0x5A).contains(value)
            let isLowercase = (0x61...0x7A).contains(value)
            guard isUppercase || isLowercase else {
                previousLetter = nil
                continue
            }

            letterCount += 1
            let normalized = isUppercase ? value + 0x20 : value
            if previousLetter == normalized {
                pairCount += 1
            }
            previousLetter = normalized
        }

        return letterCount == 0 ? -1 : pairCount
    }
}
