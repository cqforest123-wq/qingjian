//! 生词本英文标点构成分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishPunctuationDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = [
        "含撇号",
        "含连字符",
        "含空格（词组）",
        "纯字母单词",
        "其他符号（含数字或其他标点）",
    ]

    let rows: [Row]
    let total: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        total = entries.count
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let english = entry.english
            guard english.unicodeScalars.contains(where: Self.isEnglishLetter) else {
                invalidCount += 1
                continue
            }

            let bucket: Int
            if english.contains("'") || english.contains("’") {
                bucket = 0
            } else if english.contains("-") {
                bucket = 1
            } else if english.contains(where: \.isWhitespace) {
                bucket = 2
            } else if english.unicodeScalars.allSatisfy(Self.isEnglishLetter) {
                bucket = 3
            } else {
                bucket = 4
            }
            counts[bucket] += 1
        }

        let entryTotal = total
        func percentage(_ count: Int) -> Double {
            entryTotal == 0 ? 0 : Double(count) / Double(entryTotal) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = percentage(invalidCount)
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func isEnglishLetter(_ scalar: Unicode.Scalar) -> Bool {
        (0x41...0x5A).contains(scalar.value) || (0x61...0x7A).contains(scalar.value)
    }
}
