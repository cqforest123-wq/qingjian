//! 生词本收藏星期分布的纯逻辑汇总。
import Foundation

struct WordbookCollectWeekdayDistribution {
    struct Row: Identifiable {
        let name: String

        let count: Int

        let percentage: Double

        var id: String { name }
    }

    private static let weekdayNames = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]

    let rows: [Row]

    let total: Int

    let unknownCount: Int

    let unknownPercentage: Double

    init(entries: [QingjianEngine.WordbookEntry], now: Date = Date(),
         calendar: Calendar = .current) {
        let totalCount = entries.count
        total = totalCount
        var counts = Array(repeating: 0, count: Self.weekdayNames.count)
        var unknown = 0
        let epoch = Date(timeIntervalSince1970: 0)

        for entry in entries {
            let date = entry.savedAt
            let timestamp = date.timeIntervalSince1970
            guard timestamp.isFinite, date > epoch, date <= now else {
                unknown += 1
                continue
            }

            let calendarWeekday = calendar.component(.weekday, from: date)
            guard (1...7).contains(calendarWeekday) else {
                unknown += 1
                continue
            }
            let mondayFirstIndex = (calendarWeekday + 5) % 7
            counts[mondayFirstIndex] += 1
        }

        func percentage(_ count: Int) -> Double {
            totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.weekdayNames[index], count: counts[index],
                percentage: percentage(counts[index]))
        }
        unknownCount = unknown
        unknownPercentage = percentage(unknown)
    }

    var reconciles: Bool { rows.reduce(unknownCount) { $0 + $1.count } == total }
}
