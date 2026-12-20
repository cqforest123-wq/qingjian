//! 生词本英文单词长度中位数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishMedianWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "中位数 2 个字母及以下",
        "中位数 >2 至 3 个字母",
        "中位数 >3 至 4 个字母",
        "中位数 >4 至 5 个字母",
        "中位数 >5 个字母",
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
            guard let median = Self.medianWordLength(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if median <= 2 {
                bucket = 0
            } else if median <= 3 {
                bucket = 1
            } else if median <= 4 {
                bucket = 2
            } else if median <= 5 {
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

    private static func medianWordLength(in english: String) -> Double? {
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
        guard !wordLengths.isEmpty else { return nil }
        wordLengths.sort()

        let middle = wordLengths.count / 2
        if wordLengths.count.isMultiple(of: 2) {
            return Double(wordLengths[middle - 1] + wordLengths[middle]) / 2
        }
        return Double(wordLengths[middle])
    }
}
