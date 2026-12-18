//! 生词本中文释义长度分布的纯逻辑汇总。
import Foundation

struct WordbookChineseGlossLengthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["1–2 字", "3–4 字", "5–6 字", "7–10 字", "11 字及以上"]

    let rows: [Row]
    let total: Int
    let anomalyCount: Int
    let anomalyPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry]) {
        let totalCount = entries.count
        total = totalCount
        var counts = Array(repeating: 0, count: Self.bucketNames.count)
        var invalidCount = 0

        for entry in entries {
            let hanCount = entry.chinese.unicodeScalars.reduce(into: 0) { count, scalar in
                if (0x4E00...0x9FFF).contains(scalar.value) { count += 1 }
            }
            guard hanCount > 0 else {
                invalidCount += 1
                continue
            }
            let bucket: Int
            switch hanCount {
            case 1...2: bucket = 0
            case 3...4: bucket = 1
            case 5...6: bucket = 2
            case 7...10: bucket = 3
            default: bucket = 4
            }
            counts[bucket] += 1
        }

        func percentage(_ count: Int) -> Double {
            totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = percentage(invalidCount)
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }
}
