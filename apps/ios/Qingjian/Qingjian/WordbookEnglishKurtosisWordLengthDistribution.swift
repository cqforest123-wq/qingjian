//! 生词本英文单词长度峰度分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishKurtosisWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "超额峰度 ≤-1",
        "超额峰度 -1–<0",
        "超额峰度 0–2",
        "超额峰度 >2–5",
        "超额峰度 >5",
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
            guard let kurtosis = Self.excessKurtosis(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if kurtosis <= -1 {
                bucket = 0
            } else if kurtosis < 0 {
                bucket = 1
            } else if kurtosis <= 2 {
                bucket = 2
            } else if kurtosis <= 5 {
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

    static func excessKurtosis(in english: String) -> Double? {
        let lengths = wordLengths(in: english)
        guard lengths.count >= 2 else { return nil }

        let count = Double(lengths.count)
        let mean = lengths.reduce(0.0) { $0 + Double($1) } / count
        let centered = lengths.map { Double($0) - mean }
        let m2 = centered.reduce(0.0) { $0 + $1 * $1 } / count
        guard m2 > 0 else { return nil }
        let m4 = centered.reduce(0.0) { $0 + $1 * $1 * $1 * $1 } / count
        return m4 / (m2 * m2) - 3
    }

    private static func wordLengths(in english: String) -> [Int] {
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
        if currentWordLength > 0 { lengths.append(currentWordLength) }
        return lengths
    }
}
