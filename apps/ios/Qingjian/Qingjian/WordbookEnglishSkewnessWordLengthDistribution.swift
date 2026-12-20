//! 生词本英文单词长度偏度分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishSkewnessWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "偏度 <-1",
        "偏度 -1–<-0.5",
        "偏度 -0.5–0.5",
        "偏度 >0.5–1",
        "偏度 >1",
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
            guard let skewness = Self.skewness(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if skewness < -1 {
                bucket = 0
            } else if skewness < -0.5 {
                bucket = 1
            } else if skewness <= 0.5 {
                bucket = 2
            } else if skewness <= 1 {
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

    static func skewness(in english: String) -> Double? {
        let lengths = wordLengths(in: english)
        guard !lengths.isEmpty else { return nil }
        guard lengths.count > 1 else { return 0 }

        let mean = lengths.reduce(0.0) { $0 + Double($1) } / Double(lengths.count)
        let centered = lengths.map { Double($0) - mean }
        let m2 = centered.reduce(0.0) { $0 + $1 * $1 } / Double(lengths.count)
        guard m2 > 0 else { return 0 }
        let m3 = centered.reduce(0.0) { $0 + $1 * $1 * $1 } / Double(lengths.count)
        return m3 / pow(m2, 1.5)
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
