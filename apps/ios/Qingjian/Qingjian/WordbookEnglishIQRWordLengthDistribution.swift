//! 生词本英文单词长度四分位距分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishIQRWordLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "四分位距 =0",
        "四分位距 >0–1",
        "四分位距 >1–2",
        "四分位距 >2–3",
        "四分位距 >3",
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
            guard let iqr = Self.interquartileRange(in: entry.english) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if iqr == 0 {
                bucket = 0
            } else if iqr <= 1 {
                bucket = 1
            } else if iqr <= 2 {
                bucket = 2
            } else if iqr <= 3 {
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

    static func interquartileRange(in english: String) -> Double? {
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
        guard lengths.count > 1 else { return 0 }

        lengths.sort()
        let middle = lengths.count / 2
        let lowerHalf = Array(lengths[..<middle])
        let upperHalf = Array(lengths[(lengths.count.isMultiple(of: 2) ? middle : middle + 1)...])
        let q1 = median(of: lowerHalf)
        let q3 = median(of: upperHalf)
        return q3 - q1
    }

    private static func median(of sortedValues: [Int]) -> Double {
        let middle = sortedValues.count / 2
        if sortedValues.count.isMultiple(of: 2) {
            return (Double(sortedValues[middle - 1]) + Double(sortedValues[middle])) / 2
        }
        return Double(sortedValues[middle])
    }
}
