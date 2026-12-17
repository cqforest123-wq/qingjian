//! 生词本复习周报的纯逻辑汇总；不推测足迹中没有保存的答案类型。
import Foundation

struct ReviewWeeklyReport {
    struct Day: Identifiable {
        let date: Date
        let reviewCount: Int
        var id: Date { date }
    }

    let days: [Day]
    let totalReviews: Int
    let newSaves: Int
    let dueUnreviewed: Int
    let correctRate: Double?

    static func make(entries: [QingjianEngine.WordbookEntry],
                     footprint: QingjianEngine.LearningFootprint,
                     now: Date,
                     calendar: Calendar = .current) -> ReviewWeeklyReport {
        let startToday = calendar.startOfDay(for: now)
        let dates = (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0 - 6, to: startToday)
        }
        let days = dates.map { date -> Day in
            let key = QingjianEngine.footprintDayKey(date)
            return Day(date: date, reviewCount: max(0, footprint.daily[key]?.reviews ?? 0))
        }
        let totalReviews = days.reduce(0) { $0 + $1.reviewCount }
        let newSaves = dates.reduce(0) { total, date in
            total + max(0, footprint.daily[QingjianEngine.footprintDayKey(date)]?.saves ?? 0)
        }
        let due = entries.filter { !$0.mastered && $0.isDue(now: now) }.count
        return ReviewWeeklyReport(days: days, totalReviews: totalReviews,
                                  newSaves: newSaves, dueUnreviewed: due,
                                  correctRate: nil)
    }
}
