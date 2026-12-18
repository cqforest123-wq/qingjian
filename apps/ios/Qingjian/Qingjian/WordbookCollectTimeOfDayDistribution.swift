//! 生词本收藏时段分布的纯逻辑汇总。
import Foundation

struct WordbookCollectTimeOfDayDistribution {
    struct Row: Identifiable {
        let name: String

        let count: Int

        let percentage: Double

        var id: String { name }
    }

    private static let periodNames = ["凌晨", "上午", "下午", "晚上"]

    let rows: [Row]

    let total: Int

    let unknownCount: Int

    let unknownPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry], now: Date = Date(),
         calendar: Calendar = .current) {
        total = entries.count
        var counts = Array(repeating: 0, count: Self.periodNames.count)
        var unknown = 0
        let epoch = Date(timeIntervalSince1970: 0)

        for entry in entries {
            let date = entry.savedAt
            let timestamp = date.timeIntervalSince1970
            guard timestamp.isFinite, date > epoch, date <= now else {
                unknown += 1
                continue
            }

            let hour = calendar.component(.hour, from: date)
            guard (0..<24).contains(hour) else {
                unknown += 1
                continue
            }
            counts[hour / 6] += 1
        }

        func percentage(_ count: Int) -> Double {
            entries.isEmpty ? 0 : Double(count) / Double(entries.count) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.periodNames[index], count: counts[index],
                percentage: percentage(counts[index]))
        }
        unknownCount = unknown
        unknownPercentage = percentage(unknown)
    }

    var reconciles: Bool { rows.reduce(unknownCount) { $0 + $1.count } == total }
}
