//! 生词本英文大小写构成分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishCaseDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "全小写",
        "首字母大写其余小写",
        "全大写",
        "大小写混合",
    ]

    let rows: [Row]
    let total: Int
    let validCount: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        total = entries.count
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let letters = entry.english.unicodeScalars.filter(Self.isEnglishLetter)
            guard let first = letters.first else {
                invalidCount += 1
                continue
            }

            let uppercaseCount = letters.filter(Self.isUppercase).count
            let lowercaseCount = letters.count - uppercaseCount
            let bucket: Int
            if uppercaseCount == 0 {
                bucket = 0
            } else if uppercaseCount == letters.count {
                bucket = 2
            } else if Self.isUppercase(first), lowercaseCount == letters.count - 1 {
                bucket = 1
            } else {
                bucket = 3
            }
            counts[bucket] += 1
        }

        validCount = counts.reduce(0, +)
        let denominator = validCount
        func percentage(_ count: Int) -> Double {
            denominator == 0 ? 0 : Double(count) / Double(denominator) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = total == 0 ? 0 : Double(invalidCount) / Double(total) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func isEnglishLetter(_ scalar: Unicode.Scalar) -> Bool {
        (0x41...0x5A).contains(scalar.value) || (0x61...0x7A).contains(scalar.value)
    }

    private static func isUppercase(_ scalar: Unicode.Scalar) -> Bool {
        (0x41...0x5A).contains(scalar.value)
    }
}
