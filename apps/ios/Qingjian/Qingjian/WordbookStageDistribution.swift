//! 生词本复习档位分布的纯逻辑汇总。
import Foundation

struct WordbookStageDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    let rows: [Row]
    let anomalyCount: Int
    let anomalyPercentage: Double
    let total: Int

    init(entries: [QingjianEngine.WordbookEntry]) {
        let totalCount = entries.count
        total = totalCount
        var stageCounts = Array(repeating: 0, count: QingjianEngine.reviewIntervalsDays.count)
        var masteredCount = 0
        var invalidCount = 0

        for entry in entries {
            guard stageCounts.indices.contains(entry.reviewStage) else {
                invalidCount += 1
                continue
            }
            if entry.mastered {
                masteredCount += 1
            } else {
                stageCounts[entry.reviewStage] += 1
            }
        }

        func percentage(_ count: Int) -> Double {
            totalCount == 0 ? 0 : Double(count) / Double(totalCount) * 100
        }

        rows = stageCounts.indices.map { stage in
            let interval = QingjianEngine.reviewIntervalsDays[stage]
            let name = stage == 0 ? "第0档（新词或重排，间隔\(interval)天）" :
                "第\(stage)档（间隔\(interval)天）"
            return Row(name: name, count: stageCounts[stage],
                       percentage: percentage(stageCounts[stage]))
        } + [Row(name: "已掌握", count: masteredCount,
                 percentage: percentage(masteredCount))]
        anomalyCount = invalidCount
        anomalyPercentage = percentage(invalidCount)
    }

    var reconciles: Bool {
        rows.reduce(anomalyCount) { $0 + $1.count } == total
    }
}
