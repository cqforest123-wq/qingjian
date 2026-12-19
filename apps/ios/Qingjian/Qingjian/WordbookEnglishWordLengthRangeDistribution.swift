//! 生词本英文单词长度极差分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishWordLengthRangeDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "极差 0 个字母",
        "极差 1 至 2 个字母",
        "极差 3 至 4 个字母",
        "极差 5 至 6 个字母",
        "极差 7 个字母及以上",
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
            guard let range = Self.wordLengthRange(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if range == 0 {
                bucket = 0
            } else if range <= 2 {
                bucket = 1
            } else if range <= 4 {
                bucket = 2
            } else if range <= 6 {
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

    private static func wordLengthRange(in english: String) -> Int? {
        var wordLengths: [Int] = []
        var currentWordLength = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                currentWordLength += 1
            } else if currentWordLength > 0 {
                wordLengths.append(currentWordLength)
                currentWordLength = 0
            }
        }

        if currentWordLength > 0 {
            wordLengths.append(currentWordLength)
        }
        guard let shortest = wordLengths.min(), let longest = wordLengths.max() else { return nil }
        return longest - shortest
    }
}
