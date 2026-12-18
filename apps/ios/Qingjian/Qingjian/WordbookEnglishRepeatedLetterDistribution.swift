//! 生词本英文重复字母分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishRepeatedLetterDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["无重复字母", "1 个字母重复", "2 个字母重复", "3 个及以上字母重复"]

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
            let repeatedLetterCount = Self.repeatedLetterCount(in: entry.english)
            guard repeatedLetterCount >= 0 else {
                invalidCount += 1
                continue
            }

            counts[min(repeatedLetterCount, Self.bucketNames.count - 1)] += 1
        }

        let validTotal = counts.reduce(0, +)
        validCount = validTotal
        func percentage(_ count: Int) -> Double {
            validTotal == 0 ? 0 : Double(count) / Double(validTotal) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func repeatedLetterCount(in english: String) -> Int {
        var counts = Array(repeating: 0, count: 26)
        var letterCount = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            let index: Int
            if (0x41...0x5A).contains(value) {
                index = Int(value - 0x41)
            } else if (0x61...0x7A).contains(value) {
                index = Int(value - 0x61)
            } else {
                continue
            }

            letterCount += 1
            counts[index] += 1
        }

        guard letterCount > 0 else { return -1 }
        return counts.filter { $0 >= 2 }.count
    }
}
