//! 生词本英文最长连续元音串分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishVowelRunDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["无元音", "最长 1 个", "最长 2 个", "最长 3 个", "最长 4 个及以上"]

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
            let longestRun = Self.longestVowelRun(in: entry.english)
            guard longestRun >= 0 else {
                invalidCount += 1
                continue
            }
            counts[min(longestRun, Self.bucketNames.count - 1)] += 1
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

    private static func longestVowelRun(in english: String) -> Int {
        var letterCount = 0
        var currentRun = 0
        var longestRun = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            let isLetter = (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value)
            guard isLetter else {
                currentRun = 0
                continue
            }

            letterCount += 1
            let lowerValue = (0x41...0x5A).contains(value) ? value + 0x20 : value
            let isVowel = lowerValue == 0x61 || lowerValue == 0x65 || lowerValue == 0x69 || lowerValue == 0x6F || lowerValue == 0x75
            if isVowel {
                currentRun += 1
                longestRun = max(longestRun, currentRun)
            } else {
                currentRun = 0
            }
        }

        guard letterCount > 0 else { return -1 }
        return longestRun
    }
}
