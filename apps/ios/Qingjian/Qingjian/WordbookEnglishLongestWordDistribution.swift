//! 生词本英文最长单词长度分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLongestWordDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["1–3 个字母", "4–6 个字母", "7–9 个字母", "10 个及以上"]

    let rows: [Row]
    let total: Int
    let validCount: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let entryTotal = entries.count
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            guard let longestWordLength = Self.longestWordLength(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            switch longestWordLength {
            case 1...3: bucket = 0
            case 4...6: bucket = 1
            case 7...9: bucket = 2
            default: bucket = 3
            }
            counts[bucket] += 1
        }

        let validTotal = counts.reduce(0, +)
        let distributionRows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }

        rows = distributionRows
        total = entryTotal
        validCount = validTotal
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool {
        rows.reduce(0) { $0 + $1.count } == validCount && validCount + anomalyCount == total
    }

    private static func longestWordLength(in english: String) -> Int? {
        var currentWordLength = 0
        var longestLength = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                currentWordLength += 1
                longestLength = max(longestLength, currentWordLength)
            } else {
                currentWordLength = 0
            }
        }

        return longestLength == 0 ? nil : longestLength
    }
}
