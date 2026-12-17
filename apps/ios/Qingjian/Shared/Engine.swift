import Foundation

/// Rust 引擎的 Swift 封装（C ABI，见 Shared/QingjianFFI.h）。
/// App 与键盘扩展是两个进程，各自持有一份实例。
final class QingjianEngine {
    static let shared = QingjianEngine()

    private var state: UnsafeMutableRawPointer?
    private(set) var ready = false
    private(set) var lastError = ""
    /// 学习数据目录（`<dir>/user.tsv`）。App Group 共享容器优先，
    /// 拿不到时退回本进程的 Application Support（两进程不共享，只在内存里各学各的）。
    private(set) var learnDir: String?
    /// App Group 容器是否可用（签名构建才有；模拟器无签名构建返回 nil）。
    private(set) var appGroupAvailable = false
    /// 英文译词表是否装上（glossary-en.qj，mmap）。
    private(set) var glossLoaded = false
    /// 英文音标表是否装上（english-ipa.qj，mmap）。
    private(set) var ipaLoaded = false
    /// 例句表是否装上（examples-en.qj，mmap，Tatoeba 中英例句对）。
    private(set) var examplesLoaded = false
    private var reverseGlossaryCache: [String: (chinese: String, ipa: String)]?

    /// 常见缩略词的展开与简明释义；未知缩略词继续按原词典逻辑处理。
    private static let contractions: [String: (english: String, chinese: String)] = [
        "aren't": ("are not", "不是；没有"), "can't": ("cannot", "不能"),
        "couldn't": ("could not", "不能；不可能"), "didn't": ("did not", "没有；不"),
        "doesn't": ("does not", "不；没有"), "don't": ("do not", "不要；不"),
        "hadn't": ("had not", "未曾；没有"), "hasn't": ("has not", "尚未；没有"),
        "haven't": ("have not", "尚未；没有"), "he'd": ("he would", "他会；他将"),
        "he'll": ("he will", "他将；他会"), "he's": ("he is", "他是；他正在"),
        "i'd": ("I would", "我会；我将"), "i'll": ("I will", "我将；我会"),
        "i'm": ("I am", "我是；我正在"), "i've": ("I have", "我已经；我有"),
        "isn't": ("is not", "不是；没有"), "it'd": ("it would", "它会；它将"),
        "it'll": ("it will", "它将；它会"), "it's": ("it is", "它是；它正在"),
        "let's": ("let us", "让我们"), "mustn't": ("must not", "不许；不得"),
        "shan't": ("shall not", "不应；不会"), "she'd": ("she would", "她会；她将"),
        "she'll": ("she will", "她将；她会"), "she's": ("she is", "她是；她正在"),
        "shouldn't": ("should not", "不应该"), "that's": ("that is", "那是；那正在"),
        "there's": ("there is", "有；存在"), "they'd": ("they would", "他们会；他们将"),
        "they'll": ("they will", "他们将；他们会"), "they're": ("they are", "他们是；他们正在"),
        "they've": ("they have", "他们已经；他们有"), "wasn't": ("was not", "不是；没有"),
        "we'd": ("we would", "我们会；我们将"), "we'll": ("we will", "我们将；我们会"),
        "we're": ("we are", "我们是；我们正在"), "we've": ("we have", "我们已经；我们有"),
        "weren't": ("were not", "不是；没有"), "what's": ("what is", "是什么；怎么了"),
        "who's": ("who is", "是谁"), "won't": ("will not", "不会；不愿"),
        "wouldn't": ("would not", "不会；不愿"), "you're": ("you are", "你是；你正在"),
        "you'd": ("you would", "你会；你将"), "you'll": ("you will", "你将；你会"),
        "you've": ("you have", "你已经；你有"),
    ]

    /// 仅列出词义明确对应的英式拼写，查不到美式词条时仍走原有词形逻辑。
    private static let britishSpellings: [String: String] = [
        "colour": "color", "favourite": "favorite", "behaviour": "behavior",
        "honour": "honor", "neighbour": "neighbor", "labour": "labor",
        "flavour": "flavor", "humour": "humor", "centre": "center",
        "theatre": "theater", "litre": "liter", "metre": "meter",
        "fibre": "fiber", "organise": "organize", "realise": "realize",
        "recognise": "recognize", "apologise": "apologize", "defence": "defense",
        "offence": "offense", "grey": "gray", "aeroplane": "airplane",
        "pyjamas": "pajamas", "jewellery": "jewelry", "kerb": "curb",
        "tyre": "tire", "storey": "story", "enquiry": "inquiry",
        "ageing": "aging", "cheque": "check", "programme": "program",
        "licence": "license", "practise": "practice", "travelled": "traveled",
        "travelling": "traveling", "cancelled": "canceled", "modelling": "modeling",
        "learnt": "learned", "spelt": "spelled", "dreamt": "dreamed",
        "burnt": "burned", "leapt": "leaped", "spoilt": "spoiled",
        "whilst": "while", "amongst": "among",
    ]

    /// 词义明确的不规则词形映射；不在此表中的词继续走原有匹配逻辑。
    private static let irregularForms: [String: String] = [
        "went": "go", "gone": "go", "children": "child", "men": "man",
        "women": "woman", "feet": "foot", "teeth": "tooth", "mice": "mouse",
        "geese": "goose", "better": "good", "best": "good", "worse": "bad",
        "worst": "bad", "was": "be", "were": "be", "been": "be",
        "has": "have", "had": "have", "does": "do", "did": "do",
        "done": "do", "said": "say", "made": "make", "took": "take",
        "taken": "take", "came": "come", "gave": "give", "given": "give",
        "got": "get", "knew": "know", "known": "know", "thought": "think",
        "brought": "bring", "bought": "buy", "taught": "teach", "caught": "catch",
        "felt": "feel", "kept": "keep", "slept": "sleep", "met": "meet",
        "sat": "sit", "stood": "stand", "told": "tell", "became": "become",
        "began": "begin", "begun": "begin", "broke": "break", "broken": "break",
        "chose": "choose", "chosen": "choose", "drove": "drive", "driven": "drive",
        "ate": "eat", "eaten": "eat", "fell": "fall", "fallen": "fall",
        "forgot": "forget", "forgotten": "forget", "grew": "grow", "grown": "grow",
        "heard": "hear", "held": "hold", "lost": "lose", "paid": "pay",
        "ran": "run", "sent": "send", "spoke": "speak", "spoken": "speak",
        "spent": "spend", "swam": "swim", "swum": "swim", "wrote": "write",
        "written": "write", "wore": "wear", "worn": "wear", "won": "win",
        "understood": "understand", "built": "build", "drew": "draw", "drawn": "draw",
        "flew": "fly", "flown": "fly", "sang": "sing", "sung": "sing",
        "drank": "drink", "drunk": "drink", "seen": "see",
    ]

    /// 这些拼写常以词尾出现，但本身是常用独立词，保守保留原词条。
    private static let derivativeSuffixExclusions: Set<String> = [
        "family", "only", "early", "likely", "apply", "reply", "supply", "fly",
        "july", "business", "witness", "fitness", "please",
    ]

    /// 避免把拼写上以比较级或最高级结尾的常用独立词误还原。
    private static let comparativeExclusions: Set<String> = [
        "water", "paper", "number", "summer", "winter", "after", "over", "under",
        "other", "never", "river", "dinner", "letter", "mother", "father", "sister",
        "brother", "daughter", "teacher", "forest", "interest", "honest", "request",
        "modest", "suggest", "cover", "flower", "silver", "corner", "computer",
        "power", "proper", "offer", "enter", "center", "monster", "chapter", "finger",
        "whether", "together", "remember", "december", "november", "september", "october",
    ]

    struct ReverseGlossaryMatch {
        var typedForm: String
        var english: String
        var chinese: String
        var ipa: String
    }

    /// 从只读 `.qj` 释义表建立英文释义到中文词条的精确索引，首次请求后复用。
    func reverseGlossaryMatch(for english: String) -> ReverseGlossaryMatch? {
        let typedKey = english.lowercased()
        let contractionKey = typedKey.replacingOccurrences(of: "’", with: "'")
        if let contraction = Self.contractions[contractionKey] {
            let expandedKey = contraction.english.lowercased()
            if reverseGlossaryCache == nil { reverseGlossaryCache = Self.loadReverseGlossary() }
            let ipaKey = expandedKey.split(separator: " ").first.map(String.init) ?? expandedKey
            let ipa = reverseGlossaryCache?[expandedKey]?.ipa
                ?? reverseGlossaryCache?[ipaKey]?.ipa
                ?? reverseGlossaryCache?[contractionKey]?.ipa ?? ""
            return ReverseGlossaryMatch(
                typedForm: english, english: contraction.english,
                chinese: contraction.chinese, ipa: ipa)
        }
        let key: String
        if typedKey.hasSuffix("'s") || typedKey.hasSuffix("’s") {
            key = String(typedKey.dropLast(2))
        } else if typedKey.hasSuffix("s'") || typedKey.hasSuffix("s’") {
            key = String(typedKey.dropLast())
        } else {
            key = typedKey
        }
        guard key.count >= 2, key.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
        if reverseGlossaryCache == nil {
            reverseGlossaryCache = Self.loadReverseGlossary()
        }
        let matchedKey: String
        if let baseForm = Self.irregularForms[key], reverseGlossaryCache?[baseForm] != nil {
            matchedKey = baseForm
        } else if let americanForm = Self.britishSpellings[key],
           reverseGlossaryCache?[americanForm] != nil {
            matchedKey = americanForm
        } else if !Self.comparativeExclusions.contains(key),
                  let comparative = Self.comparativeCandidates(for: key)
                    .first(where: { reverseGlossaryCache?[$0] != nil }) {
            // 比较级与最高级优先显示原形，避免直接命中变形词条。
            matchedKey = comparative
        } else if !Self.derivativeSuffixExclusions.contains(key),
                  let derivative = Self.derivativeSuffixCandidates(for: key)
                    .first(where: { reverseGlossaryCache?[$0] != nil }) {
            // 派生词优先于直接命中（如 quickly 本身有词条），学习时先看原形。
            matchedKey = derivative
        } else if reverseGlossaryCache?[key] != nil {
            matchedKey = key
        } else {
            guard let candidate = Self.reverseGlossaryCandidates(for: key)
                .first(where: { reverseGlossaryCache?[$0] != nil }) else { return nil }
            matchedKey = candidate
        }
        guard let value = reverseGlossaryCache?[matchedKey] else { return nil }
        return ReverseGlossaryMatch(
            typedForm: english, english: matchedKey, chinese: value.chinese, ipa: value.ipa)
    }

    private static func derivativeSuffixCandidates(for word: String) -> [String] {
        var candidates: [String] = []

        func add(_ candidate: String) {
            guard candidate.count >= 2,
                  candidate.allSatisfy({ $0.isASCII && $0.isLetter }),
                  !candidates.contains(candidate) else { return }
            candidates.append(candidate)
        }

        if word.hasSuffix("ly"), word.count > 4 {
            let stem = String(word.dropLast(2))
            add(stem)
            if stem.hasSuffix("i") {
                add(String(stem.dropLast()) + "y")
            }
            add(stem + "e")
        }
        if word.hasSuffix("ness"), word.count > 5 {
            let stem = String(word.dropLast(4))
            add(stem)
            if stem.hasSuffix("i") {
                add(String(stem.dropLast()) + "y")
            }
        }
        if word.hasSuffix("ful"), word.count > 4 {
            add(String(word.dropLast(3)))
        }
        if word.hasSuffix("less"), word.count > 5 {
            add(String(word.dropLast(4)))
        }
        return candidates
    }

    private static func comparativeCandidates(for word: String) -> [String] {
        var candidates: [String] = []

        func add(_ candidate: String) {
            guard candidate.count >= 2,
                  candidate.allSatisfy({ $0.isASCII && $0.isLetter }),
                  !candidates.contains(candidate) else { return }
            candidates.append(candidate)
        }

        for suffix in ["est", "er"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            add(stem)
            if stem.hasSuffix("i") {
                add(String(stem.dropLast()) + "y")
            }
            add(stem + "e")
            if let last = stem.last, stem.count >= 2, stem.dropLast().last == last {
                add(String(stem.dropLast()))
            }
        }
        return candidates
    }

    private static func reverseGlossaryCandidates(for word: String) -> [String] {
        var candidates: [String] = []

        func add(_ candidate: String) {
            guard candidate.count >= 2,
                  candidate.allSatisfy({ $0.isASCII && $0.isLetter }),
                  !candidates.contains(candidate) else { return }
            candidates.append(candidate)
        }

        func addRemovingDoubleEnding(_ stem: String) {
            add(stem)
            guard let last = stem.last, stem.count >= 2,
                  stem.dropLast().last == last else { return }
            add(String(stem.dropLast()))
        }

        if word.hasSuffix("ies"), word.count > 3 {
            add(String(word.dropLast(3)) + "y")
        }
        if word.hasSuffix("ied"), word.count > 3 {
            add(String(word.dropLast(3)) + "y")
        }
        if word.hasSuffix("ing"), word.count > 3 {
            let stem = String(word.dropLast(3))
            add(stem)
            add(stem + "e")
            addRemovingDoubleEnding(stem)
        }
        if word.hasSuffix("ed"), word.count > 2 {
            let stem = String(word.dropLast(2))
            add(stem)
            add(String(word.dropLast()))
            addRemovingDoubleEnding(stem)
        }
        if word.hasSuffix("es"), word.count > 2,
           ["s", "x", "z", "ch", "sh"].contains(where: { word.dropLast(2).hasSuffix($0) }) {
            add(String(word.dropLast(2)))
        }
        if word.hasSuffix("s"), word.count > 2,
           !["ss", "us", "is"].contains(where: { word.hasSuffix($0) }) {
            add(String(word.dropLast()))
        }
        for suffix in ["er", "est"] where word.hasSuffix(suffix) && word.count > suffix.count + 1 {
            let stem = String(word.dropLast(suffix.count))
            add(stem)
            add(String(word.dropLast(suffix == "er" ? 1 : 2)))
            if let last = stem.last, stem.count >= 2, stem.dropLast().last == last {
                add(String(stem.dropLast()))
            }
        }
        return candidates
    }

    private static func loadReverseGlossary() -> [String: (chinese: String, ipa: String)] {
        guard let path = dataPath(name: "glossary-en"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
              data.count >= 32,
              String(data: data[0..<8], encoding: .ascii) == "QINGJIAN" else { return [:] }

        func u16(_ offset: Int) -> Int? {
            guard offset >= 0, offset + 2 <= data.count else { return nil }
            return Int(data[offset]) | (Int(data[offset + 1]) << 8)
        }
        func u32(_ offset: Int) -> Int? {
            guard offset >= 0, offset + 4 <= data.count else { return nil }
            return (0..<4).reduce(0) { $0 | (Int(data[offset + $1]) << ($1 * 8)) }
        }
        func u64(_ offset: Int) -> Int? {
            guard offset >= 0, offset + 8 <= data.count else { return nil }
            return (0..<8).reduce(0) { $0 | (Int(data[offset + $1]) << ($1 * 8)) }
        }

        guard u16(8) == 1, u16(10) == 3, let sectionCount = u32(12) else { return [:] }
        var sections: [String: Range<Int>] = [:]
        for index in 0..<sectionCount {
            let record = 32 + index * 24
            guard record + 24 <= data.count,
                  let offset = u64(record + 8), let length = u64(record + 16),
                  offset >= 0, length >= 0, offset + length <= data.count,
                  let tag = String(data: data[record..<(record + 4)], encoding: .ascii) else { return [:] }
            sections[tag] = offset..<(offset + length)
        }
        guard let textRange = sections["TEXT"], let entryRange = sections["ENTR"],
              let senseRange = sections["SENS"], entryRange.count % 12 == 0,
              senseRange.count % 20 == 0 else { return [:] }

        func string(start: Int, length: Int) -> String? {
            guard start >= 0, length >= 0, start + length <= textRange.count else { return nil }
            return String(data: data[(textRange.lowerBound + start)..<(textRange.lowerBound + start + length)], encoding: .utf8)
        }

        let pronunciations = loadPronunciations()
        // 同一个英文词常对应多个中文词（apple→檎/苹果），按中文词频选
        // 最常用的那个，次选释义再扣分；只收纯字母英文词，短语和带
        // 标点的释义打字时也命中不了，不进索引省内存。
        let frequencies = loadChineseFrequencies()
        var best: [String: (score: Double, chinese: String)] = [:]
        for entry in stride(from: entryRange.lowerBound, to: entryRange.upperBound, by: 12) {
            guard let wordStart = u32(entry), let senseStart = u32(entry + 4),
                  let wordLength = u16(entry + 8), let senseCount = u16(entry + 10),
                  let chinese = string(start: wordStart, length: wordLength),
                  senseStart + senseCount <= senseRange.count / 20 else { continue }
            let frequency = frequencies[Self.wordHash(chinese)] ?? 0
            for number in 0..<senseCount {
                let sense = senseRange.lowerBound + (senseStart + number) * 20
                guard let textStart = u32(sense), let textLength = u16(sense + 12),
                      let english = string(start: textStart, length: textLength) else { continue }
                let key = english.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                guard key.count >= 2,
                      key.allSatisfy({ $0.isASCII && $0.isLetter }) else { continue }
                let score = log1p(Double(frequency)) - Double(number) * 1.5
                if let current = best[key], current.score >= score { continue }
                best[key] = (score, chinese)
            }
        }
        var index: [String: (chinese: String, ipa: String)] = [:]
        index.reserveCapacity(best.count)
        for (key, value) in best {
            index[key] = (value.chinese, pronunciations[key] ?? "")
        }
        return index
    }

    /// 音标表同为 `.qj` mmap：只取英文码与音标列，避免加载词典对象树。
    private static func loadPronunciations() -> [String: String] {
        guard let path = dataPath(name: "english-ipa"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
              data.count >= 32, String(data: data[0..<8], encoding: .ascii) == "QINGJIAN" else { return [:] }
        func integer(_ offset: Int, bytes: Int) -> Int? {
            guard offset >= 0, bytes > 0, bytes <= 8, offset + bytes <= data.count else { return nil }
            return (0..<bytes).reduce(0) { $0 | (Int(data[offset + $1]) << ($1 * 8)) }
        }
        guard integer(8, bytes: 2) == 1, integer(10, bytes: 2) == 5,
              let sectionCount = integer(12, bytes: 4) else { return [:] }
        var textRange: Range<Int>?
        var entriesRange: Range<Int>?
        for index in 0..<sectionCount {
            let record = 32 + index * 24
            guard record + 24 <= data.count,
                  let offset = integer(record + 8, bytes: 8),
                  let length = integer(record + 16, bytes: 8),
                  offset + length <= data.count,
                  let tag = String(data: data[record..<(record + 4)], encoding: .ascii) else { return [:] }
            if tag == "TEXT" { textRange = offset..<(offset + length) }
            if tag == "ENTR" { entriesRange = offset..<(offset + length) }
        }
        guard let textRange, let entriesRange, entriesRange.count % 16 == 0 else { return [:] }
        func string(_ start: Int, _ length: Int) -> String? {
            guard start >= 0, length >= 0, start + length <= textRange.count else { return nil }
            return String(data: data[(textRange.lowerBound + start)..<(textRange.lowerBound + start + length)], encoding: .utf8)
        }
        var result: [String: String] = [:]
        for record in stride(from: entriesRange.lowerBound, to: entriesRange.upperBound, by: 16) {
            guard let codeStart = integer(record, bytes: 4),
                  let ipaStart = integer(record + 4, bytes: 4),
                  let codeLength = integer(record + 12, bytes: 2),
                  let ipaLength = integer(record + 14, bytes: 2),
                  let code = string(codeStart, codeLength), let ipa = string(ipaStart, ipaLength) else { continue }
            result[code.lowercased()] = ipa
        }
        return result
    }


    /// 中文词的 FNV-1a 哈希：词频表只存哈希到词频，省键盘扩展内存。
    private static func wordHash(_ word: String) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in word.utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x0000_0100_0000_01b3
        }
        return hash
    }

    /// 主词库 `dict.qj` 的中文词频（SLOT 节：文本偏移、词频、长度）。
    /// 同词多音取最高词频。读不到就返回空表，反查退回先到先得。
    private static func loadChineseFrequencies() -> [UInt64: UInt32] {
        guard let path = dataPath(name: "dict"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
              data.count >= 32, String(data: data[0..<8], encoding: .ascii) == "QINGJIAN" else { return [:] }
        func integer(_ offset: Int, bytes: Int) -> Int? {
            guard offset >= 0, bytes > 0, bytes <= 8, offset + bytes <= data.count else { return nil }
            return (0..<bytes).reduce(0) { $0 | (Int(data[offset + $1]) << ($1 * 8)) }
        }
        guard integer(8, bytes: 2) == 1, integer(10, bytes: 2) == 1,
              let sectionCount = integer(12, bytes: 4) else { return [:] }
        var textRange: Range<Int>?
        var slotsRange: Range<Int>?
        for index in 0..<sectionCount {
            let record = 32 + index * 24
            guard record + 24 <= data.count,
                  let offset = integer(record + 8, bytes: 8),
                  let length = integer(record + 16, bytes: 8),
                  offset + length <= data.count,
                  let tag = String(data: data[record..<(record + 4)], encoding: .ascii) else { return [:] }
            if tag == "TEXT" { textRange = offset..<(offset + length) }
            if tag == "SLOT" { slotsRange = offset..<(offset + length) }
        }
        guard let textRange, let slotsRange, slotsRange.count % 12 == 0 else { return [:] }
        var result: [UInt64: UInt32] = [:]
        result.reserveCapacity(slotsRange.count / 12)
        for record in stride(from: slotsRange.lowerBound, to: slotsRange.upperBound, by: 12) {
            guard let start = integer(record, bytes: 4),
                  let frequency = integer(record + 4, bytes: 4),
                  let length = integer(record + 8, bytes: 2),
                  start + length <= textRange.count,
                  let word = String(
                    data: data[(textRange.lowerBound + start)..<(textRange.lowerBound + start + length)],
                    encoding: .utf8) else { continue }
            let hash = wordHash(word)
            if UInt32(frequency) > (result[hash] ?? 0) {
                result[hash] = UInt32(frequency)
            }
        }
        return result
    }

    struct LearningFootprint: Codable {
        var lookups = 0
        var saves = 0
        var reviews = 0
        var daily: [String: Day] = [:]

        struct Day: Codable {
            var lookups = 0
            var saves = 0
            var reviews = 0
        }
    }

    private var footprintPath: String? {
        learnDir.map { ($0 as NSString).appendingPathComponent("learning-footprint.json") }
    }

    func footprint() -> LearningFootprint {
        guard let path = footprintPath,
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let value = try? JSONDecoder().decode(LearningFootprint.self, from: data)
        else { return LearningFootprint() }
        return value
    }

    enum FootprintAction { case lookup, save, review }

    @discardableResult
    func recordFootprint(_ action: FootprintAction, now: Date = Date()) -> Bool {
        var value = footprint()
        let key = Self.footprintDayKey(now)
        var counts = value.daily[key] ?? LearningFootprint.Day()
        switch action {
        case .lookup:
            value.lookups += 1
            counts.lookups += 1
        case .save:
            value.saves += 1
            counts.saves += 1
        case .review:
            value.reviews += 1
            counts.reviews += 1
        }
        value.daily[key] = counts
        return saveFootprint(value)
    }

    @discardableResult
    private func saveFootprint(_ value: LearningFootprint) -> Bool {
        guard let path = footprintPath,
              let data = try? JSONEncoder().encode(value) else { return false }
        do {
            try data.write(to: URL(fileURLWithPath: path), options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func footprintDayKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    struct DailyWord {
        var chinese: String
        var english: String
        var pos: String
        var ipa: String
        var exampleTarget: String
        var exampleSource: String
    }

    static func dailyWordIndex(date: Date, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let day = Int(floor(date.timeIntervalSince1970 / 86_400))
        return ((day % count) + count) % count
    }

    static func dailyWordbookCandidates(_ entries: [WordbookEntry], date: Date) -> [WordbookEntry] {
        let unmastered = entries.filter { !$0.mastered }
        let preferred = unmastered.filter { $0.reviewStage == 0 || $0.isDue(now: date) }
        return preferred.isEmpty ? unmastered : preferred
    }

    func dailyWord(date: Date = Date()) -> DailyWord? {
        let entries = wordbookEntries()
        let source = Self.dailyWordbookCandidates(entries, date: date)
        if !source.isEmpty {
            let index = Self.dailyWordIndex(date: date, count: source.count)
            let entry = source[index]
            let example = wordbookExample(chinese: entry.chinese, english: entry.english)
            return DailyWord(chinese: entry.chinese, english: entry.english, pos: entry.pos,
                             ipa: entry.ipa, exampleTarget: example.english, exampleSource: example.chinese)
        }
        guard let state,
              let glossary = Self.dataPath(name: "glossary-en"),
              let ipa = Self.dataPath(name: "english-ipa"),
              let examples = Self.dataPath(name: "examples-en") else { return nil }
        let index = max(0, Int(floor(date.timeIntervalSince1970 / 86_400)))
        let raw = glossary.withCString { gp in ipa.withCString { ip in examples.withCString { ep in
            readString { qj_daily_glossary_entry(gp, ip, ep, index, $0, $1) }
        } } }
        let fields = raw.split(separator: "\t", omittingEmptySubsequences: false)
        guard fields.count == 6 else { return nil }
        return DailyWord(chinese: String(fields[0]), english: String(fields[1]), pos: String(fields[2]),
                         ipa: String(fields[3]), exampleTarget: String(fields[4]), exampleSource: String(fields[5]))
    }
    /// 学习语言（译词目标语）。原版支持英/日/西/越/德，iOS 目前只带
    /// 英文词库；日语词库数据未备（仓库里只有 37 行样例，无 glossary-ja.qj），
    /// 先把结构预留：偏好、词库文件名、个人词库与生词本都按语言分开，
    /// 日语词库到位后把 glossary-ja.qj 放进 data 并加进工程资源即可启用。
    enum LearningLanguage: String, CaseIterable {
        case english = "en"
        case japanese = "ja"
        var displayName: String { self == .english ? "英语" : "日语" }
        /// 词库资源名（不带 .qj）。
        var glossaryResource: String { "glossary-\(rawValue)" }
        /// 该语言词库文件是否已随包带上。没带上就不可选，不硬凑。
        var isAvailable: Bool { QingjianEngine.dataPath(name: glossaryResource) != nil }
    }

    /// 学习语言偏好，存 App Group 共享 defaults，主 App 改、键盘读。
    /// 存了不可用语言（词库被撤）时回退英语，不让译词整片消失。
    static var learningLanguagePref: LearningLanguage {
        get {
            let code = glossDefaults.string(forKey: "learningLanguage") ?? "en"
            let lang = LearningLanguage(rawValue: code) ?? .english
            return lang.isAvailable ? lang : .english
        }
        set { glossDefaults.set(newValue.rawValue, forKey: "learningLanguage") }
    }

    /// 个人词库文件（学习目录下 `user-glossary-<语言>.tsv`，按学习语言分开；
    /// 英语沿用既有 `user-glossary-en.tsv`。App Group 共享时主 App 与键盘
    /// 看同一份；拿不到学习目录时为 nil，个人词库不可用）。
    var personalGlossaryPath: String? {
        learnDir.map {
            ($0 as NSString).appendingPathComponent(
                "user-glossary-\(Self.learningLanguagePref.rawValue).tsv")
        }
    }

    /// 译词开关（默认开）。存 App Group 共享 defaults，主 App 改、键盘读；
    /// App Group 不可用时退回本进程 standard（两进程不共享）。
    static var glossDefaults: UserDefaults {
        UserDefaults(suiteName: KeyboardAppearance.appGroup) ?? .standard
    }
    static var glossEnabledPref: Bool {
        get {
            let d = glossDefaults
            return d.object(forKey: "glossEnabled") == nil ? true : d.bool(forKey: "glossEnabled")
        }
        set { glossDefaults.set(newValue, forKey: "glossEnabled") }
    }

    /// 模糊音规则位掩码，位序与 Rust `FuzzyRules::NAMES` 一致，缺省全关。
    static var fuzzyMaskPref: UInt32 {
        get { UInt32(truncatingIfNeeded: glossDefaults.integer(forKey: "fuzzyMask")) }
        set { glossDefaults.set(Int(newValue), forKey: "fuzzyMask") }
    }

    /// 双拼方案编号，缺省 0（全拼）。编号与 Rust `qj_set_shuangpin` 一致；
    /// 微软 / 搜狗 / 紫光的 ing 在分号键上，26 键键盘打不出，不提供。
    static var shuangpinCodePref: UInt32 {
        get { UInt32(truncatingIfNeeded: glossDefaults.integer(forKey: "shuangpinScheme")) }
        set { glossDefaults.set(Int(newValue), forKey: "shuangpinScheme") }
    }

    /// 双拼方案选项：编号与面向用户的名字。
    static let shuangpinOptions: [(code: UInt32, title: String)] = [
        (0, "全拼（关）"),
        (1, "小鹤双拼"),
        (2, "自然码"),
        (3, "智能ABC"),
        (4, "小浪双拼"),
        (5, "首道双拼"),
        (6, "拼音加加"),
    ]

    /// 简繁输出编号，缺省 0（简体）。编号与 Rust `qj_set_traditional` 一致，
    /// 顺序与桌面端设置相同；只换字形不换用语，学习数据仍是简体。
    static var traditionalCodePref: UInt32 {
        get { UInt32(truncatingIfNeeded: glossDefaults.integer(forKey: "traditionalVariant")) }
        set { glossDefaults.set(Int(newValue), forKey: "traditionalVariant") }
    }

    /// 简繁输出选项：编号与面向用户的名字。
    static let traditionalOptions: [(code: UInt32, title: String)] = [
        (0, "简体"),
        (1, "繁体（台湾）"),
        (2, "繁体（香港）"),
        (3, "繁体（通用）"),
    ]

    /// 模糊音设置项：键名、面向用户的说明与对应位。
    static let fuzzyRules: [(key: String, title: String, bit: UInt32)] = [
        ("z_zh", "z = zh（资 / 知）", 1 << 0),
        ("c_ch", "c = ch（词 / 吃）", 1 << 1),
        ("s_sh", "s = sh（丝 / 诗）", 1 << 2),
        ("n_l", "n = l（难 / 蓝）", 1 << 3),
        ("f_h", "f = h（发 / 哈）", 1 << 4),
        ("l_r", "l = r（蓝 / 然）", 1 << 5),
        ("an_ang", "an = ang（安 / 昂）", 1 << 6),
        ("en_eng", "en = eng（恩 / 哼）", 1 << 7),
        ("in_ing", "in = ing（因 / 英）", 1 << 8),
    ]

    init() {
        guard
            let dict = Self.dataPath(name: "dict"),
            let lm = Self.dataPath(name: "lm-top8")
        else {
            lastError = "找不到数据文件 dict.qj / lm-top8.qj"
            return
        }
        let learn = Self.resolveLearnDir()
        learnDir = learn.dir
        appGroupAvailable = learn.appGroup
        if let dir = learn.dir {
            state = qj_create_with_learn_dir(dict, lm, dir)
        } else {
            state = qj_create(dict, lm)
        }
        ready = state != nil
        if !ready { lastError = "qj_create 失败" }
        if let state, let gloss = Self.dataPath(name: Self.learningLanguagePref.glossaryResource) {
            if let personal = personalGlossaryPath {
                glossLoaded = qj_load_glossary_layered(state, gloss, personal) != 0
            } else {
                glossLoaded = qj_load_glossary(state, gloss) != 0
            }
        }
        // 音标表懒装：只有长按候选看详情时才用，不占键盘常驻内存。
        applyGlossPref()
        applyLearningPref()
        applyFuzzyPref()
        applyShuangpinPref()
        applyTraditionalPref()
    }

    /// 把译词开关偏好同步进引擎（键盘每次出现时调，主 App 改完即时生效）。
    func applyGlossPref() {
        guard let state else { return }
        qj_set_gloss_enabled(state, Self.glossEnabledPref ? 1 : 0)
    }

    /// 把模糊音规则同步进引擎，改偏好后即时重查当前候选。
    func applyFuzzyPref() {
        guard let state else { return }
        qj_set_fuzzy(state, Self.fuzzyMaskPref)
    }

    /// 把双拼方案同步进引擎，改偏好后即时重查当前输入。
    func applyShuangpinPref() {
        guard let state else { return }
        qj_set_shuangpin(state, Self.shuangpinCodePref)
    }

    /// 把简繁输出同步进引擎，改偏好后即时重查当前候选。
    func applyTraditionalPref() {
        guard let state else { return }
        qj_set_traditional(state, Self.traditionalCodePref)
    }

    /// 本进程上次见到的清零代次（见 CandidateLearning.generationKey）。
    private var lastLearningGeneration = CandidateLearning.generation

    /// 把候选排序学习开关同步进引擎（键盘每次出现时调）。
    func applyLearningPref() {
        guard let state else { return }
        qj_set_learning(state, CandidateLearning.isEnabled ? 1 : 0)
    }

    /// 清空全部候选排序学习（主 App「清零」）：本进程内存与落盘文件一起清，
    /// 再把清零代次 +1，通知键盘扩展下次出现时清它内存里的旧表。
    /// 个人词库、生词本、常用短语、剪贴板历史都不动。
    func clearCandidateLearning() {
        guard let state else { return }
        qj_clear_learning(state)
        CandidateLearning.bumpGeneration()
        lastLearningGeneration = CandidateLearning.generation
    }

    /// 键盘出现时调：主 App 清过零（代次变了）就清本进程内存里的旧表，
    /// 免得下次落盘把已清掉的数据写回来。没开完全访问时读不到共享
    /// 代次，这一步自然不生效（主 App 文案已如实说明）。
    func syncCandidateLearningGeneration() {
        let generation = CandidateLearning.generation
        guard generation != lastLearningGeneration else { return }
        lastLearningGeneration = generation
        guard let state else { return }
        qj_clear_learning(state)
    }

    /// 已学条数（读学习目录文件；目录拿不到时全 0，不编造）。
    func candidateLearningStats() -> CandidateLearning.Stats {
        CandidateLearning.stats(learnDir: learnDir)
    }

    /// 重读个人词库文件（主 App 增删后，键盘每次出现时调）。
    func reloadPersonalGlossary() {
        guard let state else { return }
        _ = qj_reload_personal_glossary(state)
    }

    deinit {
        if let state { qj_destroy(state) }
    }

    /// 数据文件：扩展包内优先；容器 App 从内嵌的键盘 appex 里找。
    static func dataPath(name: String) -> String? {
        if let p = Bundle.main.path(forResource: name, ofType: "qj") { return p }
        if let plugIns = Bundle.main.builtInPlugInsPath {
            let appex = (plugIns as NSString).appendingPathComponent("QingjianKeyboard.appex")
            if let b = Bundle(path: appex), let p = b.path(forResource: name, ofType: "qj") {
                return p
            }
        }
        return nil
    }

    /// 学习目录：App Group 共享容器优先（`group.com.predestina.qingjian/learning`），
    /// 拿不到（模拟器无签名构建）退回本进程 Application Support。
    /// 目录建不出来返回 nil，引擎退回只在内存里学。
    static func resolveLearnDir() -> (dir: String?, appGroup: Bool) {
        let fm = FileManager.default
        if let container = fm.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.predestina.qingjian"
        ) {
            let dir = container.appendingPathComponent("learning", isDirectory: true)
            if (try? fm.createDirectory(at: dir, withIntermediateDirectories: true)) != nil {
                return (dir.path, true)
            }
            return (dir.path, true)
        }
        if let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let dir = base
                .appendingPathComponent("Qingjian", isDirectory: true)
                .appendingPathComponent("learning", isDirectory: true)
            if (try? fm.createDirectory(at: dir, withIntermediateDirectories: true)) != nil {
                return (dir.path, false)
            }
            return (dir.path, false)
        }
        return (nil, false)
    }

    var isComposing: Bool {
        guard let state else { return false }
        return qj_is_composing(state) != 0
    }

    var preedit: String {
        guard let state else { return "" }
        return readString { qj_preedit(state, $0, $1) }
    }

    /// 光标在拼音行里的字符下标（`preedit` 的字符位置）。
    var cursor: Int {
        guard let state else { return 0 }
        return qj_cursor(state)
    }

    var candidates: [String] {
        guard let state else { return [] }
        let n = qj_candidate_count(state)
        return (0..<n).map { i in readString { qj_candidate(state, i, $0, $1) } }
    }

    /// 每个候选的英文译词（与 candidates 等长；没译词为空串）。
    var candidateGlosses: [String] {
        guard let state else { return [] }
        let n = qj_candidate_count(state)
        return (0..<n).map { i in readString { qj_candidate_gloss(state, i, $0, $1) } }
    }

    /// 点译词上屏英文。返回上屏文字（nil 表示该候选没译词，组合不动）。
    func selectGloss(_ index: Int) -> String? {
        guard let state else { return nil }
        guard qj_select_gloss(state, index) != 0 else { return nil }
        return lastCommit
    }

    /// 一条释义详情（长按候选的详情面板用）。
    struct GlossSense {
        var pos: String
        var text: String
        var ipa: String
        /// 生词标记：这条译词还没见过几轮（核心按词汇记录填）。
        var fresh: Bool = false
        /// 例句（学习语言）与其中文译文，来自随包 examples-en.qj
        /// （Tatoeba，CC BY 2.0 FR）；查不到为空串，面板标注暂无。
        var exampleTarget: String = ""
        var exampleSource: String = ""
    }

    /// 候选的全部释义详情：候选词、是否个人词条、释义列表（最多两条）。
    /// 没译词返回 nil。
    func glossDetail(_ index: Int) -> (word: String, isPersonal: Bool, senses: [GlossSense])? {
        guard let state else { return nil }
        ensureIpaLoaded()
        ensureExamplesLoaded()
        let raw = readString { qj_candidate_gloss_detail(state, index, $0, $1) }
        let lines = raw.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count >= 2 else { return nil }
        let head = lines[0].split(separator: "\t", omittingEmptySubsequences: false)
        guard head.count == 2 else { return nil }
        let senses = lines.dropFirst().map { line -> GlossSense in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            return GlossSense(
                pos: f.count > 0 ? String(f[0]) : "",
                text: f.count > 1 ? String(f[1]) : "",
                ipa: f.count > 2 ? String(f[2]) : "",
                fresh: f.count > 3 && f[3] == "1",
                exampleTarget: f.count > 4 ? String(f[4]) : "",
                exampleSource: f.count > 5 ? String(f[5]) : "")
        }
        return (String(head[0]), head[1] == "1", senses)
    }

    /// 主 App 导出生词本时按中文词与英文释义查 Tatoeba 例句。
    func wordbookExample(chinese: String, english: String) -> (english: String, chinese: String) {
        ensureExamplesLoaded()
        guard let state else { return ("", "") }
        let zh = chinese.withCString { zhPtr in
            english.withCString { enPtr in
                readString { qj_wordbook_example(state, zhPtr, enPtr, $0, $1) }
            }
        }
        let fields = zh.split(separator: "\t", omittingEmptySubsequences: false)
        guard fields.count == 2 else { return ("", "") }
        return (String(fields[0]), String(fields[1]))
    }

    /// 点详情面板第 `sense` 条释义上屏英文。返回上屏文字（nil 表示没这条）。
    func selectGlossSense(_ index: Int, sense: Int) -> String? {
        guard let state else { return nil }
        guard qj_select_gloss_sense(state, index, sense) != 0 else { return nil }
        return lastCommit
    }


    /// 例句表首次看详情时才装（mmap，约 0.8MB 文件页按需摸）。
    private func ensureExamplesLoaded() {
        // 例句表是英文专属（Tatoeba 中英句对）；日语暂无例句数据。
        guard Self.learningLanguagePref == .english,
              let state, !examplesLoaded,
              let examples = Self.dataPath(name: "examples-en") else { return }
        examplesLoaded = qj_load_examples(state, examples) != 0
    }

    /// 音标表首次用时才装（mmap，4.4MB 文件页按需摸）。
    private func ensureIpaLoaded() {
        // 音标表是英文专属；日语的读音走词条 reading 字段（假名），不装音标表。
        guard Self.learningLanguagePref == .english,
              let state, !ipaLoaded, let ipa = Self.dataPath(name: "english-ipa") else { return }
        ipaLoaded = qj_load_pronunciations(state, ipa) != 0
    }

    // MARK: - 个人词库（主 App 增删查，文件与键盘共享）

    /// 个人词库全部条目（中文词、英文译文），按中文词排序。
    func personalEntries() -> [(word: String, english: String)] {
        guard let path = personalGlossaryPath else { return [] }
        let raw = readString { qj_personal_list(path, $0, $1) }
        return raw.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard f.count == 2 else { return nil }
            return (String(f[0]), String(f[1]))
        }
    }

    /// 个人词库加/改一条并落盘，同时让本进程引擎重读。
    @discardableResult
    func personalSet(word: String, english: String) -> Bool {
        guard let path = personalGlossaryPath else { return false }
        let ok = qj_personal_set(path, word, english) != 0
        if ok { reloadPersonalGlossary() }
        return ok
    }

    /// 个人词库删一条并落盘，同时让本进程引擎重读。
    @discardableResult
    func personalRemove(word: String) -> Bool {
        guard let path = personalGlossaryPath else { return false }
        let ok = qj_personal_remove(path, word) != 0
        if ok { reloadPersonalGlossary() }
        return ok
    }

    /// 个人词库导出文本：每行 `中文词\t英文`（TSV），与导入格式一致，可手改。
    func personalExportText() -> String {
        personalEntries().map { "\($0.word)\t\($0.english)" }.joined(separator: "\n")
    }

    /// 导入对账报告：总行数 = 空行/注释/表头 + 新增 + 覆盖 + 重复 + 坏行，
    /// 每行恰算一次；reconciles 自检，界面把拆分原样报给用户。
    struct GlossaryImportReport {
        var totalLines = 0
        var ignoredLines = 0
        var added = 0
        var updated = 0
        var duplicates = 0
        var skipped = 0
        /// 整份文件被拒（如生词本没表头、文件不可写）时的原因；nil 表示正常导入。
        var rejectedReason: String?
        var reconciles: Bool {
            totalLines == ignoredLines + added + updated + duplicates + skipped
        }
    }

    /// 解析导入 TSV：每行 `中文词\t英文`；空行与 # 开头注释跳过并计数；
    /// 没有制表符或任一侧为空的行算坏行跳过并计数，不猜分隔符。
    static func personalParseImport(_ text: String)
        -> (entries: [(word: String, english: String)], report: GlossaryImportReport) {
        var entries: [(word: String, english: String)] = []
        var report = GlossaryImportReport()
        if text.isEmpty { return (entries, report) }
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            report.totalLines += 1
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") {
                report.ignoredLines += 1
                continue
            }
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard f.count >= 2 else { report.skipped += 1; continue }
            let word = f[0].trimmingCharacters(in: .whitespaces)
            let english = f[1].trimmingCharacters(in: .whitespaces)
            guard !word.isEmpty, !english.isEmpty else { report.skipped += 1; continue }
            entries.append((word, english))
        }
        return (entries, report)
    }

    /// 导入 TSV 进个人词库：新词新增、同词不同译文覆盖、与已有完全相同
    /// 或文件内重复算重复（文件内以最后一行为准），坏行跳过。
    /// 返回对账报告；落盘失败的条目改记坏行，总数仍对得上。
    func personalImport(text: String) -> GlossaryImportReport {
        let parsed = Self.personalParseImport(text)
        var report = parsed.report
        let existing = Dictionary(
            personalEntries().map { ($0.word, $0.english) },
            uniquingKeysWith: { first, _ in first })
        var seenInFile: Set<String> = []
        var finalByWord: [String: String] = [:]
        var classByWord: [String: String] = [:]
        for entry in parsed.entries {
            if seenInFile.contains(entry.word) {
                report.duplicates += 1
            } else {
                seenInFile.insert(entry.word)
                if let old = existing[entry.word] {
                    if old == entry.english {
                        report.duplicates += 1
                        classByWord[entry.word] = "duplicate"
                    } else {
                        report.updated += 1
                        classByWord[entry.word] = "updated"
                    }
                } else {
                    report.added += 1
                    classByWord[entry.word] = "added"
                }
            }
            finalByWord[entry.word] = entry.english
        }
        for (word, english) in finalByWord {
            // 与已有完全相同且文件内没再改的，不用重写。
            if classByWord[word] == "duplicate", existing[word] == english { continue }
            if !personalSet(word: word, english: english) {
                report.skipped += 1
                switch classByWord[word] {
                case "added": report.added -= 1
                case "updated": report.updated -= 1
                default: report.duplicates -= 1
                }
                report.rejectedReason = "个人词库文件不可写（App Group 不可用时键盘与主 App 不共享）"
            }
        }
        return report
    }

    /// 把导出文本写成临时 .tsv 文件供系统分享（存文件/发给别人都是真文件，
    /// 不是一坨文本）。写失败返回 nil，界面明说。
    func exportFileURL(fileName: String, text: String) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(fileName)
        do {
            try (text.hasSuffix("\n") ? text : text + "\n")
                .write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    // MARK: - 生词本（键盘收藏译词，主 App 查看；文件与键盘共享）

    /// 生词本一条：中文词、英文、音标、词性、收藏时间，外加复习进度。
    /// 复习间隔 1/3/7/15 天：收藏后 1 天到期，认识推进一档（封顶 15 天），
    /// 不认识回到 1 天。本地文件存，不推送、不打卡。
    struct WordbookEntry: Identifiable {
        var chinese: String
        var english: String
        var ipa: String
        var pos: String
        var savedAt: Date
        /// 复习档位 0...3，对应下次间隔 reviewIntervalsDays[stage]。
        var reviewStage: Int = 0
        /// 下次到期时间；nil 表示还没复习过，按收藏时间 +1 天算。
        var nextReviewAt: Date?
        /// 已掌握：复习卡或生词本里手动标记，退出到期队列与每日一词，
        /// 仍留在生词本可查、可取消掌握（取消后按原到期时间重新排队）。
        var mastered: Bool = false
        var id: String { chinese + "\t" + english.lowercased() }
        var dueAt: Date {
            nextReviewAt ?? savedAt.addingTimeInterval(86400)
        }
        func isDue(now: Date = Date()) -> Bool { dueAt <= now }
    }

    /// 复习间隔（天）：收藏后 1 天，认识后依次 3、7、15 天，之后保持 15 天。
    static let reviewIntervalsDays = [1, 3, 7, 15]

    struct WordbookStatistics {
        let total: Int
        let due: Int
        let notDue: Int
        let mastered: Int
        let stages: [Int]
        let nextDueAt: Date?
        let savedLastSevenDays: Int
    }

    /// 仅使用生词本已有字段计算；边界统一为当前时刻与近七个 24 小时。
    static func wordbookStatistics(_ entries: [WordbookEntry], now: Date) -> WordbookStatistics {
        var stages = Array(repeating: 0, count: reviewIntervalsDays.count)
        for entry in entries {
            let stage = min(max(entry.reviewStage, 0), reviewIntervalsDays.count - 1)
            stages[stage] += 1
        }
        // 对账：总数 = 已到期 + 未到期 + 已掌握（已掌握不进到期口径）。
        let mastered = entries.filter { $0.mastered }.count
        let due = entries.filter { !$0.mastered && $0.isDue(now: now) }.count
        let next = entries.filter { !$0.mastered }.map(\.dueAt).filter { $0 > now }.min()
        let since = now.addingTimeInterval(-7 * 86400)
        let recent = entries.filter { $0.savedAt >= since && $0.savedAt <= now }.count
        return WordbookStatistics(total: entries.count, due: due,
                                  notDue: entries.count - due - mastered, mastered: mastered,
                                  stages: stages, nextDueAt: next, savedLastSevenDays: recent)
    }

    /// 按自然日统计未掌握生词的到期预报；桶依次为逾期/今天、明天至第六天、七天以后。
    static func wordbookDueForecast(_ entries: [WordbookEntry], now: Date,
                                    calendar: Calendar = .current) -> [Int] {
        var buckets = Array(repeating: 0, count: 8)
        let today = calendar.startOfDay(for: now)
        for entry in entries where !entry.mastered {
            let dueDay = calendar.startOfDay(for: entry.dueAt)
            let difference = calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0
            let bucket = difference <= 0 ? 0 : (difference <= 6 ? difference : 7)
            buckets[bucket] += 1
        }
        return buckets
    }

    /// 生词本文件（按学习语言分开：英语沿用既有 `wordbook.tsv` 不迁移，
    /// 其他语言 `wordbook-<语言>.tsv`；App Group 共享时键盘收藏、
    /// 主 App 立刻看得到；拿不到学习目录时为 nil）。
    var wordbookPath: String? {
        let lang = Self.learningLanguagePref
        let name = lang == .english ? "wordbook.tsv" : "wordbook-\(lang.rawValue).tsv"
        return learnDir.map { ($0 as NSString).appendingPathComponent(name) }
    }

    /// 生词本全部条目，按收藏时间倒序（新收藏在最前）。
    func wordbookEntries() -> [WordbookEntry] {
        guard let path = wordbookPath,
              let raw = try? String(contentsOfFile: path, encoding: .utf8)
        else { return [] }
        return raw.split(separator: "\n").compactMap { line -> WordbookEntry? in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            // 旧格式 5 列（无复习进度）；7 列多复习档位与下次到期；
            // 8 列再多已掌握标记（1/0）。旧文件缺列按未掌握读，不迁移。
            guard f.count >= 5, let epoch = Double(f[0]) else { return nil }
            var entry = WordbookEntry(
                chinese: String(f[1]), english: String(f[2]),
                ipa: String(f[3]), pos: String(f[4]),
                savedAt: Date(timeIntervalSince1970: epoch))
            if f.count >= 7, let stage = Int(f[5]), let next = Double(f[6]) {
                entry.reviewStage = min(max(stage, 0), Self.reviewIntervalsDays.count - 1)
                entry.nextReviewAt = next > 0 ? Date(timeIntervalSince1970: next) : nil
            }
            if f.count >= 8 { entry.mastered = f[7] == "1" }
            return entry
        }.sorted { $0.savedAt > $1.savedAt }
    }

    func wordbookContains(chinese: String, english: String) -> Bool {
        wordbookEntries().contains {
            $0.chinese == chinese && $0.english.lowercased() == english.lowercased()
        }
    }

    /// 收藏一条。已在生词本里（中文+英文相同，英文不分大小写）不重复加，
    /// 返回 false；新加成功返回 true。落盘失败也返回 false 且不留半截文件。
    @discardableResult
    func wordbookAdd(chinese: String, english: String, ipa: String, pos: String) -> Bool {
        let chinese = chinese.trimmingCharacters(in: .whitespaces)
        let english = english.trimmingCharacters(in: .whitespaces)
        guard !chinese.isEmpty, !english.isEmpty,
              !wordbookContains(chinese: chinese, english: english)
        else { return false }
        var entries = wordbookEntries()
        entries.append(WordbookEntry(
            chinese: chinese, english: english, ipa: ipa, pos: pos, savedAt: Date()))
        let saved = wordbookSave(entries)
        if saved { recordFootprint(.save) }
        return saved
    }

    /// 生词本删一条并落盘。
    @discardableResult
    func wordbookRemove(chinese: String, english: String) -> Bool {
        let entries = wordbookEntries().filter {
            !($0.chinese == chinese && $0.english.lowercased() == english.lowercased())
        }
        return wordbookSave(entries)
    }

    /// 将条目的复习进度重置为第一档并落盘；不存在时不创建新条目。
    @discardableResult
    func wordbookResetReview(chinese: String, english: String,
                             now: Date = Date()) -> Bool {
        var entries = wordbookEntries()
        guard let index = entries.firstIndex(where: {
            $0.chinese == chinese && $0.english.lowercased() == english.lowercased()
        }) else { return false }
        entries[index].reviewStage = 0
        entries[index].nextReviewAt = now.addingTimeInterval(86400)
        entries[index].mastered = false
        return wordbookSave(entries)
    }

    private func wordbookSave(_ entries: [WordbookEntry]) -> Bool {
        guard let path = wordbookPath else { return false }
        let clean = { (s: String) in
            s.replacingOccurrences(of: "\t", with: " ")
                .replacingOccurrences(of: "\n", with: " ")
        }
        let text = entries.map {
            [String($0.savedAt.timeIntervalSince1970), clean($0.chinese),
             clean($0.english), clean($0.ipa), clean($0.pos),
             String($0.reviewStage),
             String($0.nextReviewAt?.timeIntervalSince1970 ?? 0),
             $0.mastered ? "1" : "0"]
                .joined(separator: "\t")
        }.joined(separator: "\n") + (entries.isEmpty ? "" : "\n")
        do {
            try text.write(toFile: path, atomically: true, encoding: .utf8)
            return true
        } catch {
            return false
        }
    }

    /// 撤销一次复习：按中英文定位并整条替换为答题前快照，再回退对应日期的足迹。
    /// 条目不存在或任一落盘失败返回 false；失败时尽量恢复答题后的条目状态。
    @discardableResult
    func wordbookRestore(_ snapshot: WordbookEntry, reviewedAt: Date) -> Bool {
        var entries = wordbookEntries()
        guard let index = entries.firstIndex(where: {
            $0.chinese == snapshot.chinese
                && $0.english.lowercased() == snapshot.english.lowercased()
        }) else { return false }
        let answeredEntry = entries[index]
        entries[index] = snapshot
        guard wordbookSave(entries) else { return false }

        var value = footprint()
        let dayKey = Self.footprintDayKey(reviewedAt)
        var day = value.daily[dayKey] ?? LearningFootprint.Day()
        value.reviews = max(0, value.reviews - 1)
        day.reviews = max(0, day.reviews - 1)
        value.daily[dayKey] = day
        guard saveFootprint(value) else {
            var rollback = wordbookEntries()
            if let rollbackIndex = rollback.firstIndex(where: {
                $0.chinese == answeredEntry.chinese
                    && $0.english.lowercased() == answeredEntry.english.lowercased()
            }) {
                rollback[rollbackIndex] = answeredEntry
                _ = wordbookSave(rollback)
            }
            return false
        }
        return true
    }

    /// 已到期的生词，按到期时间先后（最久没复习的在最前）。
    func wordbookDueEntries(now: Date = Date()) -> [WordbookEntry] {
        wordbookEntries().filter { !$0.mastered && $0.isDue(now: now) }
            .sorted { $0.dueAt < $1.dueAt }
    }

    /// 下一批生词的到期时间（没有生词返回 nil）。复习页无到期词时明说用。
    func wordbookNextDueAt(now: Date = Date()) -> Date? {
        wordbookEntries().filter { !$0.mastered }.map(\.dueAt).filter { $0 > now }.min()
    }

    /// 标记/取消已掌握并落盘。掌握后退出到期队列；取消后按原到期时间
    /// 重新排队（到期时间不改，多半立刻到期，如实如此）。
    /// 复习卡里标记时 recordReview=true，计一次复习足迹；列表里改不计。
    @discardableResult
    func wordbookSetMastered(chinese: String, english: String, mastered: Bool,
                             recordReview: Bool = false, now: Date = Date()) -> WordbookEntry? {
        var entries = wordbookEntries()
        guard let i = entries.firstIndex(where: {
            $0.chinese == chinese && $0.english.lowercased() == english.lowercased()
        }) else { return nil }
        let original = entries[i]
        entries[i].mastered = mastered
        guard wordbookSave(entries) else { return nil }
        if recordReview && !recordFootprint(.review, now: now) {
            entries[i] = original
            _ = wordbookSave(entries)
            return nil
        }
        return entries[i]
    }

    /// 复习一条并落盘：认识推进一档（1→3→7→15 天，封顶保持 15），
    /// 不认识回到 1 天。返回更新后的条目；条目不存在返回 nil。
    @discardableResult
    func wordbookReview(chinese: String, english: String, known: Bool,
                        now: Date = Date()) -> WordbookEntry? {
        var entries = wordbookEntries()
        guard let i = entries.firstIndex(where: {
            $0.chinese == chinese && $0.english.lowercased() == english.lowercased()
        }) else { return nil }
        let original = entries[i]
        if known {
            entries[i].reviewStage = min(entries[i].reviewStage + 1,
                                         Self.reviewIntervalsDays.count - 1)
        } else {
            entries[i].reviewStage = 0
        }
        let days = Self.reviewIntervalsDays[entries[i].reviewStage]
        entries[i].nextReviewAt = now.addingTimeInterval(Double(days) * 86400)
        guard wordbookSave(entries) else { return nil }
        guard recordFootprint(.review, now: now) else {
            entries[i] = original
            _ = wordbookSave(entries)
            return nil
        }
        return entries[i]
    }

    /// UI 测试种子（仅 Debug 主 App 在环境变量开关下调用）：清空模拟器生词本，
    /// 再写入一条已到期、一条未到期和一条已掌握记录，隔离复习队列测试。
    func wordbookSeedReviewDemo(now: Date = Date()) {
        // 仅 Debug 测试种子会清空模拟器生词本；正式版本不会调用此方法。
        let entries = [WordbookEntry(
            chinese: "你好", english: "hello", ipa: "/həˈloʊ/", pos: "int.",
            savedAt: now.addingTimeInterval(-2 * 86400),
            reviewStage: 0, nextReviewAt: now.addingTimeInterval(-86400)),
        WordbookEntry(
            chinese: "谢谢", english: "thank", ipa: "/θæŋk/", pos: "v.",
            savedAt: now, reviewStage: 0,
            nextReviewAt: now.addingTimeInterval(86400)),
        // 已掌握且早已到期：不应进复习队列，统计单列对账。
        WordbookEntry(
            chinese: "再见", english: "bye", ipa: "/baɪ/", pos: "int.",
            savedAt: now.addingTimeInterval(-30 * 86400),
            reviewStage: 3, nextReviewAt: now.addingTimeInterval(-86400),
            mastered: true)]
        _ = wordbookSave(entries)
    }

    /// 预报 UI 测试专用种子，覆盖已到期、明天、七天以后与已掌握。
    func wordbookSeedDueForecastDemo(now: Date = Date(), calendar: Calendar = .current) {
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
        }
        let entries = [
            WordbookEntry(chinese: "你好", english: "hello", ipa: "/həˈloʊ/", pos: "int.",
                          savedAt: day(-2), nextReviewAt: day(-1)),
            WordbookEntry(chinese: "谢谢", english: "thank", ipa: "/θæŋk/", pos: "v.",
                          savedAt: now, nextReviewAt: day(1)),
            WordbookEntry(chinese: "早安", english: "morning", ipa: "/ˈmɔːrnɪŋ/", pos: "n.",
                          savedAt: now, nextReviewAt: day(7)),
            WordbookEntry(chinese: "再见", english: "bye", ipa: "/baɪ/", pos: "int.",
                          savedAt: day(-30), nextReviewAt: day(-1), mastered: true)
        ]
        _ = wordbookSave(entries)
    }

    enum WordbookExportFormat {
        case tsv
        case anki
    }

    /// 导出字段转义成单行，确保所有记录列数一致。
    static func cleanExportField(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\t", with: "\\t")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    func wordbookExportText(format: WordbookExportFormat) -> String {
        let columns = ["中文", "英文释义", "音标", "词性", "英文例句", "例句中文译文", "收藏日期", "复习档位", "下次到期", "已掌握"]
        let rows = wordbookEntries().map { entry in
            let example = wordbookExample(chinese: entry.chinese, english: entry.english)
            let date = ISO8601DateFormatter().string(from: entry.savedAt)
            let due = ISO8601DateFormatter().string(from: entry.dueAt)
            return [entry.chinese, entry.english, entry.ipa, entry.pos, example.english,
                    example.chinese, date, "\(entry.reviewStage)（\(Self.reviewIntervalsDays[entry.reviewStage])天）", due,
                    entry.mastered ? "是" : "否"]
                .map(Self.cleanExportField)
        }
        let attribution: String
        switch format {
        case .tsv:
            attribution = "# 青简生词本 TSV；例句来源：Tatoeba，CC BY 2.0 FR（https://tatoeba.org）"
            return ([attribution, columns.joined(separator: "\t")] + rows.map { $0.joined(separator: "\t") }).joined(separator: "\n")
        case .anki:
            attribution = "# 青简生词本 Anki 导入格式；例句来源：Tatoeba，CC BY 2.0 FR（https://tatoeba.org）"
            let header = ["#separator:tab", "#html:false", "#columns:中文\t英文释义\t音标\t词性\t英文例句\t例句中文译文\t收藏日期\t复习档位\t下次到期\t已掌握", attribution]
            return (header + rows.map { $0.joined(separator: "\t") }).joined(separator: "\n")
        }
    }

    /// 导出转义的逆操作：\\ \t \r \n 还原；未知转义原样保留反斜杠。
    static func unescapeExportField(_ value: String) -> String {
        var out = ""
        var iterator = value.makeIterator()
        while let ch = iterator.next() {
            guard ch == "\\", let next = iterator.next() else {
                out.append(ch)
                continue
            }
            switch next {
            case "\\": out.append("\\")
            case "t": out.append("\t")
            case "r": out.append("\r")
            case "n": out.append("\n")
            default:
                out.append("\\")
                out.append(next)
            }
        }
        return out
    }

    /// 解析青简格式与带明确中英文列名的通用词表。
    /// 数据行须 9 列（旧导出，无已掌握）或 10 列；中文/英文为空、
    /// 日期或档位或已掌握写坏的行算坏行跳过并计数。例句两列不存
    /// （例句按词现查随包表，导入不带回）。重复判定在 wordbookImport。
    static func wordbookParseImport(_ text: String, now: Date = Date())
        -> (entries: [WordbookEntry], report: GlossaryImportReport) {
        var entries: [WordbookEntry] = []
        var report = GlossaryImportReport()
        let text = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        if text.isEmpty {
            report.rejectedReason = "文件是空的"
            return (entries, report)
        }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.hasSuffix("\r") ? String($0.dropLast()) : String($0) }
        func isQingjianHeader(_ line: String) -> Bool {
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            return (f.count == 9 || f.count == 10) && f[0] == "中文" && f[1] == "英文释义"
        }
        func headerContents(_ line: String) -> String {
            line.hasPrefix("#columns:")
                ? String(line.dropFirst("#columns:".count)) : line
        }
        func isHeaderLine(_ line: String) -> Bool {
            isQingjianHeader(line) || isQingjianHeader(headerContents(line))
        }
        func parseCSV(_ line: String) -> [String]? {
            var fields: [String] = []
            var field = ""
            var quoted = false
            var closedQuote = false
            let chars = Array(line)
            var index = 0
            while index < chars.count {
                let ch = chars[index]
                if quoted {
                    if ch == "\"" {
                        if index + 1 < chars.count, chars[index + 1] == "\"" {
                            field.append("\"")
                            index += 1
                        } else {
                            quoted = false
                            closedQuote = true
                        }
                    } else {
                        field.append(ch)
                    }
                } else if ch == "," {
                    fields.append(field)
                    field = ""
                    closedQuote = false
                } else if ch == "\"" {
                    guard field.trimmingCharacters(in: .whitespaces).isEmpty
                            && !closedQuote else { return nil }
                    field = ""
                    quoted = true
                } else if closedQuote && (ch == " " || ch == "\t") {
                    continue
                } else {
                    guard !closedQuote else { return nil }
                    field.append(ch)
                }
                index += 1
            }
            guard !quoted else { return nil }
            fields.append(field)
            return fields
        }
        func genericHeader(_ line: String, delimiter: Character) -> [Int]? {
            let contents = headerContents(line)
            let fields: [String]?
            if delimiter == "\t" {
                fields = contents.split(separator: "\t", omittingEmptySubsequences: false)
                    .map(String.init)
            } else {
                fields = parseCSV(contents)
            }
            guard let fields, (2...4).contains(fields.count) else { return nil }
            var mapping: [String: Int] = [:]
            for (index, rawName) in fields.enumerated() {
                let name = rawName.trimmingCharacters(in: .whitespaces).lowercased()
                let key: String
                switch name {
                case "中文", "中文词", "汉字", "chinese", "zh": key = "chinese"
                case "英文", "英文释义", "释义", "english", "en", "meaning", "definition":
                    key = "english"
                case "音标", "ipa", "phonetic", "pronunciation": key = "ipa"
                case "词性", "pos", "part of speech": key = "pos"
                default: return nil
                }
                guard mapping[key] == nil else { return nil }
                mapping[key] = index
            }
            guard mapping["chinese"] != nil, mapping["english"] != nil else { return nil }
            return [mapping["chinese"]!, mapping["english"]!, mapping["ipa"] ?? -1,
                    mapping["pos"] ?? -1]
        }
        let hasQingjianHeader = lines.contains(where: isHeaderLine)
        let separatorDirective = lines.first(where: {
            $0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("#separator:")
        })?.trimmingCharacters(in: .whitespaces).lowercased()
        let genericHeaderLine = lines.first { line in
            guard line.hasPrefix("#columns:")
                    || !line.trimmingCharacters(in: .whitespaces).hasPrefix("#") else {
                return false
            }
            let inferred: Character = separatorDirective == "#separator:comma" ? ","
                : separatorDirective == "#separator:tab" ? "\t"
                : (line.contains("\t") ? "\t" : ",")
            return genericHeader(line, delimiter: inferred) != nil
        }
        let genericDelimiter = genericHeaderLine.map { line -> Character in
            if separatorDirective == "#separator:comma" { return "," }
            if separatorDirective == "#separator:tab" { return "\t" }
            return line.contains("\t") ? "\t" : ","
        } ?? (separatorDirective == "#separator:comma" ? "," : "\t")
        let genericMapping = genericHeaderLine.flatMap {
            genericHeader($0, delimiter: genericDelimiter)
        }
        let iso = ISO8601DateFormatter()
        for line in lines {
            report.totalLines += 1
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") || isHeaderLine(line)
                || line == genericHeaderLine {
                report.ignoredLines += 1
                continue
            }
            guard hasQingjianHeader || genericMapping != nil else {
                report.skipped += 1
                continue
            }
            if !hasQingjianHeader, let mapping = genericMapping {
                let fields: [String]?
                if genericDelimiter == "\t" {
                    fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                        .map { unescapeExportField(String($0)) }
                } else {
                    fields = parseCSV(line)
                }
                let headerLine = genericHeaderLine ?? ""
                let expectedCount: Int
                if genericDelimiter == "\t" {
                    expectedCount = headerContents(headerLine)
                        .split(separator: "\t", omittingEmptySubsequences: false).count
                } else {
                    expectedCount = parseCSV(headerContents(headerLine))?.count ?? 0
                }
                guard let fields, fields.count == expectedCount else {
                    report.skipped += 1
                    continue
                }
                let values = fields.map { $0.trimmingCharacters(in: .whitespaces) }
                let chinese = values[mapping[0]]
                let english = values[mapping[1]]
                guard !chinese.isEmpty, !english.isEmpty else {
                    report.skipped += 1
                    continue
                }
                let ipa = mapping[2] >= 0 ? values[mapping[2]] : ""
                let pos = mapping[3] >= 0 ? values[mapping[3]] : ""
                entries.append(WordbookEntry(chinese: chinese, english: english,
                    ipa: ipa, pos: pos, savedAt: now, reviewStage: 0,
                    nextReviewAt: nil, mastered: false))
                continue
            }
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
                .map { unescapeExportField(String($0))
                    .trimmingCharacters(in: .whitespaces) }
            guard f.count == 9 || f.count == 10,
                  !f[0].isEmpty, !f[1].isEmpty else {
                report.skipped += 1
                continue
            }
            let savedAt: Date
            if f[6].isEmpty {
                savedAt = now
            } else if let date = iso.date(from: f[6]) {
                savedAt = date
            } else {
                report.skipped += 1
                continue
            }
            var stage = 0
            if !f[7].isEmpty {
                let digits = f[7].prefix { $0.isNumber }
                guard let value = Int(digits) else {
                    report.skipped += 1
                    continue
                }
                stage = min(max(value, 0), reviewIntervalsDays.count - 1)
            }
            var nextReviewAt: Date?
            if !f[8].isEmpty {
                guard let date = iso.date(from: f[8]) else {
                    report.skipped += 1
                    continue
                }
                nextReviewAt = date
            }
            var mastered = false
            if f.count == 10 {
                switch f[9].lowercased() {
                case "是", "1", "true": mastered = true
                case "否", "0", "false", "": mastered = false
                default:
                    report.skipped += 1
                    continue
                }
            }
            entries.append(WordbookEntry(
                chinese: f[0], english: f[1], ipa: f[2], pos: f[3],
                savedAt: savedAt, reviewStage: stage,
                nextReviewAt: nextReviewAt, mastered: mastered))
        }
        if !hasQingjianHeader && genericMapping == nil {
            report.rejectedReason = "没找到明确表头，整份没导入；请使用青简 TSV / Anki，或带中文/英文释义（如 English,Chinese）的通用词表"
        }
        return (entries, report)
    }

    /// 导入生词本：新词连收藏日期/复习档位/到期/已掌握一起进来；
    /// 已在生词本里（中文+英文相同，英文不分大小写）或文件内重复的
    /// 只计数不覆盖——本机复习进度不被导入文件冲掉。一次落盘，
    /// 落盘失败新增改记坏行，对账仍成立。
    func wordbookImport(text: String, now: Date = Date()) -> GlossaryImportReport {
        let parsed = Self.wordbookParseImport(text, now: now)
        var report = parsed.report
        var entries = wordbookEntries()
        var seen = Set(entries.map { $0.chinese + "\t" + $0.english.lowercased() })
        var newEntries: [WordbookEntry] = []
        for entry in parsed.entries {
            let key = entry.chinese + "\t" + entry.english.lowercased()
            if seen.contains(key) {
                report.duplicates += 1
            } else {
                seen.insert(key)
                newEntries.append(entry)
                report.added += 1
            }
        }
        if !newEntries.isEmpty {
            entries.append(contentsOf: newEntries)
            if !wordbookSave(entries) {
                report.skipped += report.added
                report.added = 0
                report.rejectedReason = "生词本文件不可写（App Group 不可用时键盘与主 App 不共享）"
            }
        }
        return report
    }

    @discardableResult
    func push(_ ch: Character) -> Bool {
        guard let state, let scalar = ch.unicodeScalars.first else { return false }
        return qj_push(state, scalar.value) != 0
    }

    /// 退格。返回 true 表示引擎吃掉了（正在组句）；false 表示壳应直接删文档字符。
    func backspace() -> Bool {
        guard let state else { return false }
        return qj_backspace(state) != 0
    }

    /// 长按退格：删光标前一整个音节。返回 true 表示引擎吃掉了。
    func deleteSyllable() -> Bool {
        guard let state else { return false }
        return qj_delete_syllable(state) != 0
    }

    /// 光标左移。返回 true 表示移了。
    func cursorLeft() -> Bool {
        guard let state else { return false }
        return qj_cursor_left(state) != 0
    }

    /// 光标右移。返回 true 表示移了。
    func cursorRight() -> Bool {
        guard let state else { return false }
        return qj_cursor_right(state) != 0
    }

    /// 选候选。返回上屏文字（nil 表示没选中；"" 表示前缀词先 hold 住，未立即上屏）。
    func select(_ index: Int) -> String? {
        guard let state else { return nil }
        guard qj_select(state, index) != 0 else { return nil }
        return lastCommit
    }

    /// 空格。组句中返回首选上屏文字；否则返回 nil（壳自己插空格）。
    func space() -> String? {
        guard let state else { return nil }
        guard qj_space(state) != 0 else { return nil }
        return lastCommit
    }

    /// 回车。组句中返回原样拼音；否则返回 nil（壳自己换行）。
    func commitRaw() -> String? {
        guard let state else { return nil }
        guard qj_commit_raw(state) != 0 else { return nil }
        return lastCommit
    }

    /// 把学习数据落盘（只在脏时写，原子写入，失败不报错）。
    func flush() {
        guard let state else { return }
        qj_flush(state)
    }

    func reset() {
        guard let state else { return }
        qj_reset(state)
    }

    var lastCommit: String {
        guard let state else { return "" }
        return readString { qj_last_commit(state, $0, $1) }
    }

    /// iOS 字体自检（bamboo-slip FontLibrary::system，iOS 分支）。
    static func fontSelfTest() -> String {
        guard let raw = qj_font_self_test() else { return "error: null" }
        defer { qj_free_string(raw) }
        return String(cString: raw)
    }

    /// 本进程 phys_footprint（MB，TASK_VM_INFO）。自检看内存量级用：
    /// 数据文件走 mmap，只算摸过的页，footprint 应远小于数据文件总大小。
    static func physFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return -1 }
        return Double(info.phys_footprint) / 1_048_576
    }


    // MARK: - P3 诊断（自检页一页看全，真机截图即可回报）

    /// 键盘扩展把自己的 footprint 与共享状态写进 App Group defaults，
    /// 主 App 自检页读出来。键盘未开完全访问时写不进共享区，
    /// 主 App 会显示「未收到扩展上报」，这本身就是诊断结论。
    func reportExtensionDiagnostics() {
        let d = Self.glossDefaults
        d.set(Self.physFootprintMB(), forKey: "extFootprintMB")
        d.set(Date().timeIntervalSince1970, forKey: "extReportTime")
        d.set(Self.glossEnabledPref, forKey: "extGlossEnabled")
        d.set(personalEntries().count, forKey: "extPersonalCount")
        d.set(glossLoaded, forKey: "extGlossLoaded")
        d.set(ipaLoaded, forKey: "extIpaLoaded")
        d.set(appGroupAvailable, forKey: "extAppGroup")
    }

    private static func fileMB(_ path: String?) -> String {
        guard let path,
              let attrs = try? FileManager.default.attributesOfItem(atPath: path),
              let size = attrs[.size] as? NSNumber
        else { return "缺失" }
        return String(format: "%.1fMB", Double(size.int64Value) / 1_048_576)
    }

    /// 一页诊断文本：版本、两进程 footprint、App Group 共享状态、
    /// 个人词库条数与最后同步（文件修改时间）、数据文件大小与装载状态。
    /// 数据文件全部 mmap，只算摸过的页，footprint 应远小于文件总和。
    func diagnosticsText() -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        let fmt = DateFormatter()
        fmt.dateFormat = "MM-dd HH:mm:ss"
        var lines: [String] = []
        lines.append("版本 \(version) (\(build)) 引擎\(ready ? "就绪" : "未就绪：\(lastError)")")
        lines.append(String(format: "主 App physFootprintMB=%.1f", Self.physFootprintMB()))
        let d = Self.glossDefaults
        if d.object(forKey: "extReportTime") != nil {
            let t = Date(timeIntervalSince1970: d.double(forKey: "extReportTime"))
            lines.append(String(
                format: "键盘扩展 physFootprintMB=%.1f（上报于 %@）",
                d.double(forKey: "extFootprintMB"), fmt.string(from: t)))
            lines.append("扩展看到：译词开关=\(d.bool(forKey: "extGlossEnabled") ? "开" : "关") 个人词库=\(d.integer(forKey: "extPersonalCount"))条 译词表=\(d.bool(forKey: "extGlossLoaded") ? "已装" : "未装") 音标表=\(d.bool(forKey: "extIpaLoaded") ? "已装" : "未装") AppGroup=\(d.bool(forKey: "extAppGroup") ? "可用" : "不可用")")
        } else {
            lines.append("键盘扩展：未收到上报（先打开青简键盘打几个字；仍无则键盘未允许完全访问，共享区写不进）")
        }
        lines.append("App Group：\(appGroupAvailable ? "可用" : "不可用（模拟器无签名或未授权）")")
        lines.append("译词开关（主 App 读）：\(Self.glossEnabledPref ? "开" : "关")")
        lines.append("学习语言：\(Self.learningLanguagePref.displayName)（\(Self.learningLanguagePref.rawValue)）")
        var personalLine = "个人词库：\(personalEntries().count)条"
        if let path = personalGlossaryPath,
           let attrs = try? FileManager.default.attributesOfItem(atPath: path),
           let mtime = attrs[.modificationDate] as? Date {
            personalLine += "，最后同步 \(fmt.string(from: mtime))"
        } else {
            personalLine += "，文件尚不存在（加一条即生成）"
        }
        lines.append(personalLine)
        lines.append("学习目录：\(learnDir ?? "无（只在内存）")")
        lines.append("数据文件（mmap）：dict \(Self.fileMB(Self.dataPath(name: "dict"))) / lm \(Self.fileMB(Self.dataPath(name: "lm-top8"))) / 译词 \(Self.fileMB(Self.dataPath(name: "glossary-en")))\(glossLoaded ? "已装" : "未装") / 音标 \(Self.fileMB(Self.dataPath(name: "english-ipa")))\(ipaLoaded ? "已装" : "懒装未触发") / 例句 \(Self.fileMB(Self.dataPath(name: "examples-en")))\(examplesLoaded ? "已装" : "懒装未触发")")
        return lines.joined(separator: "\n")
    }

    /// 长时打字压力：多组拼音循环选词上屏，采样 footprint。
    /// 模拟器与真机都能在自检页点跑；返回一页结果文本。
    func stressTest(iterations: Int = 500) -> String {
        guard ready else { return "引擎未就绪：\(lastError)" }
        let samples = ["nihao", "woxiangqubeijing", "xiexie", "jintian", "xuexi",
                       "zhongguo", "pengyou", "gongzuo", "shijian", "diannao"]
        reset()
        let startMB = Self.physFootprintMB()
        var peakMB = startMB
        var curve: [String] = [String(format: "%.1f", startMB)]
        var commits = 0
        let t0 = Date()
        for i in 0..<iterations {
            for ch in samples[i % samples.count] { _ = push(ch) }
            if let c = select(0), !c.isEmpty { commits += 1 }
            reset()
            if (i + 1) % 50 == 0 {
                let mb = Self.physFootprintMB()
                peakMB = max(peakMB, mb)
                curve.append(String(format: "%.1f", mb))
            }
        }
        let endMB = Self.physFootprintMB()
        let secs = Date().timeIntervalSince(t0)
        let result = String(
            format: "stressDone iterations=%d commits=%d 用时=%.1fs physFootprintMB 起=%.1f 峰=%.1f 终=%.1f 增长=%.1f\n曲线(每50次): %@",
            iterations, commits, secs, startMB, peakMB, endMB, endMB - startMB,
            curve.joined(separator: " → "))
        Self.glossDefaults.set(result, forKey: "lastStress")
        return result
    }

    private func readString(_ get: (UnsafeMutablePointer<CChar>?, Int) -> Int) -> String {
        let need = get(nil, 0)
        if need == 0 { return "" }
        var buf = [CChar](repeating: 0, count: need + 1)
        _ = get(&buf, buf.count)
        return String(cString: buf)
    }
}
