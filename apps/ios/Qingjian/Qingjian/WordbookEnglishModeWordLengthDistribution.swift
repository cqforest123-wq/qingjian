//! 生词本英文单词长度众数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishModeWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "众数 2 个字母及以下",
        "众数 3 个字母",
        "众数 4 个字母",
        "众数 5 个字母",
        "众数 6 个及以上字母",
    ]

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
            guard let mode = Self.modeWordLength(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if mode <= 2 {
                bucket = 0
            } else if mode == 3 {
                bucket = 1
            } else if mode == 4 {
                bucket = 2
            } else if mode == 5 {
                bucket = 3
            } else {
                bucket = 4
            }
            counts[bucket] += 1
        }

        let validTotal = counts.reduce(0, +)
        rows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }
        total = entryTotal
        validCount = validTotal
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool {
        rows.reduce(0) { $0 + $1.count } == validCount && validCount + anomalyCount == total
    }

    private static func modeWordLength(in english: String) -> Int? {
        var frequencies: [Int: Int] = [:]
        var currentWordLength = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                currentWordLength += 1
            } else if currentWordLength > 0 {
                frequencies[currentWordLength, default: 0] += 1
                currentWordLength = 0
            }
        }

        if currentWordLength > 0 {
            frequencies[currentWordLength, default: 0] += 1
        }
        return frequencies.max { left, right in
            left.value == right.value ? left.key > right.key : left.value < right.value
        }?.key
    }
}
