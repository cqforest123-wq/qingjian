//! 生词本英文单词末个五十三连辅音位置分布的纯逻辑汇总。
import Foundation

struct WordbookEnglishLastTriquinquagintupleConsonantPositionDistribution {
    struct Row: Identifiable {
        let label: String
        let count: Int
        let percentage: Double?

        var id: String { label }
    }

    private static let labels = ["倒数第 53 位起五十三连辅音", "倒数第 54 位起五十三连辅音", "倒数第 55 位起五十三连辅音", "倒数第 56 位起五十三连辅音", "倒数第 57 位+起五十三连辅音", "无五十三连辅音"]
    let rows: [Row]
    let total: Int
    let invalidCount: Int
    let invalidPercentage: Double?
    let peakLabel: String?
    private let words: [String]

    init(words: [String]) {
        self.words = words
        let counts = Self.recount(words)
        total = words.count
        invalidCount = counts.invalid
        invalidPercentage = words.isEmpty ? nil : Double(counts.invalid) / Double(words.count) * 100
        rows = Self.labels.indices.map { index in
            Row(label: Self.labels[index], count: counts.buckets[index], percentage: words.isEmpty ? nil : Double(counts.buckets[index]) / Double(words.count) * 100)
        }
        let maximum = counts.buckets.max() ?? 0
        peakLabel = maximum == 0 ? nil : Self.labels[counts.buckets.firstIndex(of: maximum)!]
    }

    private static func lastTriquinquagintupleConsonantBucket(in word: String) -> Int? {
        let letters = word.unicodeScalars.compactMap { scalar -> UInt32? in
            let value = scalar.value
            if (0x41...0x5A).contains(value) { return value + 0x20 }
            if (0x61...0x7A).contains(value) { return value }
            return nil
        }
        guard !letters.isEmpty else { return nil }
        let vowels: Set<UInt32> = [0x61, 0x65, 0x69, 0x6F, 0x75]
        for index in letters.indices.dropLast(52).reversed() where (!vowels.contains(letters[index]) && !vowels.contains(letters[index + 1]) && !vowels.contains(letters[index + 2]) && !vowels.contains(letters[index + 3]) && !vowels.contains(letters[index + 4]) && !vowels.contains(letters[index + 5]) && !vowels.contains(letters[index + 6]) && !vowels.contains(letters[index + 7]) && !vowels.contains(letters[index + 8]) && !vowels.contains(letters[index + 9]) && !vowels.contains(letters[index + 10]) && !vowels.contains(letters[index + 11]) && !vowels.contains(letters[index + 12]) && !vowels.contains(letters[index + 13]) && !vowels.contains(letters[index + 14]) && !vowels.contains(letters[index + 15]) && !vowels.contains(letters[index + 16]) && !vowels.contains(letters[index + 17]) && !vowels.contains(letters[index + 18]) && !vowels.contains(letters[index + 19]) && !vowels.contains(letters[index + 20]) && !vowels.contains(letters[index + 21]) && !vowels.contains(letters[index + 22]) && !vowels.contains(letters[index + 23]) && !vowels.contains(letters[index + 24]) && !vowels.contains(letters[index + 25])) && (!vowels.contains(letters[index + 26]) && !vowels.contains(letters[index + 27]) && !vowels.contains(letters[index + 28]) && !vowels.contains(letters[index + 29]) && !vowels.contains(letters[index + 30]) && !vowels.contains(letters[index + 31]) && !vowels.contains(letters[index + 32]) && !vowels.contains(letters[index + 33]) && !vowels.contains(letters[index + 34]) && !vowels.contains(letters[index + 35]) && !vowels.contains(letters[index + 36]) && !vowels.contains(letters[index + 37]) && !vowels.contains(letters[index + 38]) && !vowels.contains(letters[index + 39]) && !vowels.contains(letters[index + 40]) && !vowels.contains(letters[index + 41]) && !vowels.contains(letters[index + 42]) && !vowels.contains(letters[index + 43]) && !vowels.contains(letters[index + 44]) && !vowels.contains(letters[index + 45]) && !vowels.contains(letters[index + 46]) && !vowels.contains(letters[index + 47]) && !vowels.contains(letters[index + 48]) && !vowels.contains(letters[index + 49]) && !vowels.contains(letters[index + 50]) && !vowels.contains(letters[index + 51]) && !vowels.contains(letters[index + 52])) {
            return min(letters.count - index - 53, 4)
        }
        return 5
    }

    private static func recount(_ words: [String]) -> (buckets: [Int], invalid: Int) {
        var buckets = Array(repeating: 0, count: labels.count)
        var invalid = 0
        for word in words {
            guard let bucket = lastTriquinquagintupleConsonantBucket(in: word) else { invalid += 1; continue }
            buckets[bucket] += 1
        }
        return (buckets, invalid)
    }

    var reconciles: Bool {
        let recomputed = Self.recount(words)
        return recomputed.buckets == rows.map(\.count) && recomputed.invalid == invalidCount
            && recomputed.buckets.reduce(0, +) + recomputed.invalid == total
    }
}
