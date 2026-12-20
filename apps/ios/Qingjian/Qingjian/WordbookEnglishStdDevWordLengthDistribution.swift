//! 生词本英文单词长度总体标准差分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishStdDevWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "标准差 ≤0.5",
        "标准差 >0.5–1",
        "标准差 >1–1.5",
        "标准差 >1.5–2",
        "标准差 >2",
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
            guard let deviation = Self.wordLengthStandardDeviation(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if deviation <= 0.5 {
                bucket = 0
            } else if deviation <= 1 {
                bucket = 1
            } else if deviation <= 1.5 {
                bucket = 2
            } else if deviation <= 2 {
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

    private static func wordLengthStandardDeviation(in english: String) -> Double? {
        var lengths: [Int] = []
        var currentWordLength = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                currentWordLength += 1
            } else if currentWordLength > 0 {
                lengths.append(currentWordLength)
                currentWordLength = 0
            }
        }

        if currentWordLength > 0 {
            lengths.append(currentWordLength)
        }
        guard !lengths.isEmpty else { return nil }

        let mean = Double(lengths.reduce(0, +)) / Double(lengths.count)
        let variance = lengths.reduce(0.0) { partial, length in
            let difference = Double(length) - mean
            return partial + difference * difference
        } / Double(lengths.count)
        return variance.squareRoot()
    }
}
