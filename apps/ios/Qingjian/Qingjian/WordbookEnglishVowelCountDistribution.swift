//! 生词本英文元音个数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishVowelCountDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["无元音", "1 个元音", "2 个元音", "3 个元音", "4 个及以上元音"]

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
            let letters = Self.englishLetters(in: entry.english)
            guard !letters.isEmpty else {
                invalidCount += 1
                continue
            }

            let vowelCount = letters.filter { [UInt32(97), 101, 105, 111, 117].contains($0) }.count
            let bucket = min(vowelCount, Self.bucketNames.count - 1)
            counts[bucket] += 1
        }

        let validTotal = counts.reduce(0, +)
        let distributionRows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }

        rows = distributionRows
        total = entryTotal
        validCount = validTotal
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func englishLetters(in english: String) -> [UInt32] {
        english.unicodeScalars.compactMap { scalar in
            let value = scalar.value
            guard (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) else { return nil }
            return value >= 0x41 && value <= 0x5A ? value + 0x20 : value
        }
    }
}
