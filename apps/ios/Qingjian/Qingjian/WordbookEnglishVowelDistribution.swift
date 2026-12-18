//! 生词本英文元音占比分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishVowelDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let vowelCodes: Set<UInt8> = [
        0x41, 0x45, 0x49, 0x4F, 0x55,
        0x61, 0x65, 0x69, 0x6F, 0x75,
    ]

    private static let bucketNames = [
        "无元音（0%）",
        "1–25%",
        "26–40%",
        "41–55%",
        "56%以上",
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
            let letters = entry.english.utf8.filter {
                (0x41...0x5A).contains($0) || (0x61...0x7A).contains($0)
            }
            guard !letters.isEmpty else {
                invalidCount += 1
                continue
            }

            let vowels = letters.filter { Self.vowelCodes.contains($0) }
            let percent = Int((Double(vowels.count) / Double(letters.count) * 100).rounded())
            let bucket: Int
            switch percent {
            case 0: bucket = 0
            case 1...25: bucket = 1
            case 26...40: bucket = 2
            case 41...55: bucket = 3
            default: bucket = 4
            }
            counts[bucket] += 1
        }

        let totalCount = total
        func percentage(_ count: Int) -> Double {
            totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100
        }

        rows = counts.indices.map { index in
            Row(
                name: Self.bucketNames[index],
                count: counts[index],
                percentage: percentage(counts[index])
            )
        }
        anomalyCount = invalidCount
        anomalyPercentage = percentage(invalidCount)
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }
}
