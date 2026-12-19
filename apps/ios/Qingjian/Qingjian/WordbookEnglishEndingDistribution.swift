//! 生词本英文词尾构成分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishEndingDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["以 e 结尾", "以其他元音结尾", "以 y 结尾", "以其他辅音结尾"]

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
            guard let ending = Self.lastEnglishLetter(in: entry.english) else {
                invalidCount += 1
                continue
            }
            counts[Self.bucketIndex(for: ending)] += 1
        }

        let validTotal = counts.reduce(0, +)
        validCount = validTotal
        rows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: validTotal == 0 ? 0 : Double(counts[index]) / Double(validTotal) * 100
            )
        }
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func lastEnglishLetter(in english: String) -> UInt32? {
        for scalar in english.unicodeScalars.reversed() {
            let value = scalar.value
            if (0x41...0x5A).contains(value) || (0x61...0x7A).contains(value) {
                return value >= 0x41 && value <= 0x5A ? value + 0x20 : value
            }
        }
        return nil
    }

    private static func bucketIndex(for letter: UInt32) -> Int {
        switch letter {
        case 0x65: 0
        case 0x61, 0x69, 0x6F, 0x75: 1
        case 0x79: 2
        default: 3
        }
    }
}
