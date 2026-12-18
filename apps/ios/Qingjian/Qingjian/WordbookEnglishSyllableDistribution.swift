//! 生词本英文音节数分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishSyllableDistribution {
    struct Row: Identifiable {
        let name: String
        let count: Int
        let percentage: Double

        var id: String { name }
    }

    private static let bucketNames = ["1 音节", "2 音节", "3 音节", "4 音节及以上"]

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
            let syllableCount = Self.syllableCount(in: entry.english)
            guard syllableCount > 0 else {
                invalidCount += 1
                continue
            }

            counts[min(syllableCount, Self.bucketNames.count) - 1] += 1
        }

        let validTotal = counts.reduce(0, +)
        validCount = validTotal
        func percentage(_ count: Int) -> Double {
            validTotal == 0 ? 0 : Double(count) / Double(validTotal) * 100
        }

        rows = counts.indices.map { index in
            Row(name: Self.bucketNames[index], count: counts[index], percentage: percentage(counts[index]))
        }
        anomalyCount = invalidCount
        anomalyPercentage = entryTotal == 0 ? 0 : Double(invalidCount) / Double(entryTotal) * 100
    }

    var reconciles: Bool { rows.reduce(anomalyCount) { $0 + $1.count } == total }

    private static func syllableCount(in english: String) -> Int {
        var count = 0
        var inVowelGroup = false

        for scalar in english.unicodeScalars {
            let isEnglishLetter = (0x41...0x5A).contains(scalar.value) || (0x61...0x7A).contains(scalar.value)
            guard isEnglishLetter else {
                inVowelGroup = false
                continue
            }

            let value = scalar.value | 0x20
            let isVowel = [0x61, 0x65, 0x69, 0x6F, 0x75].contains(value)
            if isVowel, !inVowelGroup {
                count += 1
            }
            inVowelGroup = isVowel
        }

        return count
    }
}
