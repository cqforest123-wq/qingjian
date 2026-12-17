//! 生词本收藏月份分布的纯逻辑汇总。
import Foundation

struct WordbookCollectMonthDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    let rows: [Row]
    let total: Int

    init(entries: [QingjianEngine.WordbookEntry], now: Date = Date(),
         calendar: Calendar = .current) {
        let totalCount = entries.count
        total = totalCount
        guard !entries.isEmpty,
              let currentMonth = calendar.dateInterval(of: .month, for: now) else {
            rows = []
            return
        }

        var monthStarts: [Date] = []
        for offset in 0..<6 {
            guard let month = calendar.date(byAdding: .month, value: -offset,
                                            to: currentMonth.start) else { break }
            monthStarts.append(month)
        }
        let monthNames = monthStarts.map { date -> String in
            let components = calendar.dateComponents([.year, .month], from: date)
            return "\(components.year ?? 0)年\(components.month ?? 0)月"
        }
        var counts = Array(repeating: 0, count: monthStarts.count + 2)
        let earliestStart = monthStarts.last ?? currentMonth.start
        let epoch = Date(timeIntervalSince1970: 0)

        for entry in entries {
            let date = entry.savedAt
            if date > now || date < epoch {
                counts[monthStarts.count + 1] += 1
            } else if date < earliestStart {
                counts[monthStarts.count] += 1
            } else if let index = monthStarts.firstIndex(where: { start in
                guard let interval = calendar.dateInterval(of: .month, for: start) else {
                    return false
                }
                return interval.contains(date)
            }) {
                counts[index] += 1
            } else {
                counts[monthStarts.count] += 1
            }
        }

        let names = monthNames + ["更早", "日期异常"]
        rows = zip(names, counts).map { name, count in
            Row(name: name, count: count,
                percentage: Double(count) / Double(totalCount) * 100)
        }
    }

    var reconciles: Bool { rows.reduce(0) { $0 + $1.count } == total }
}
