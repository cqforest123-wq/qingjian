//! 生词本英文最长连续辅音串分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishConsonantClusterDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["无辅音", "最长 1 个", "最长 2 个", "最长 3 个", "最长 4 个及以上"]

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
            let longestCluster = Self.longestConsonantCluster(in: entry.english)
            guard longestCluster >= 0 else {
                invalidCount += 1
                continue
            }

            counts[min(longestCluster, Self.bucketNames.count - 1)] += 1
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

    private static func longestConsonantCluster(in english: String) -> Int {
        var letterCount = 0
        var currentCluster = 0
        var longestCluster = 0

        for scalar in english.unicodeScalars {
            let value = scalar.value
            let isLetter = (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value)
            guard isLetter else {
                currentCluster = 0
                continue
            }

            letterCount += 1
            let lowerValue = (0x41...0x5A).contains(value) ? value + 0x20 : value
            let isVowel = lowerValue == 0x61 || lowerValue == 0x65 || lowerValue == 0x69 || lowerValue == 0x6F || lowerValue == 0x75
            if isVowel {
                currentCluster = 0
            } else {
                currentCluster += 1
                longestCluster = max(longestCluster, currentCluster)
            }
        }

        guard letterCount > 0 else { return -1 }
        return longestCluster
    }
}
