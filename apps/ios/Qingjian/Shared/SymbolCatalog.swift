import Foundation

/// 符号页目录：分类符号表 + 常用置顶（按使用次数、最近使用排序）。
/// 主 App 与键盘扩展共用；使用记录存 App Group 共享 defaults，
/// 拿不到共享容器时退本进程 standard（模拟器无签名即如此，不假装跨进程同步）。
enum SymbolCatalog {
enum Category: String, CaseIterable, Identifiable {
case frequent
case punctuation
case math
case currency
case arrows
case other

var id: String { rawValue}
var title: String {
switch self {
case.frequent: "常用"
case.punctuation: "标点"
case.math: "数学"
case.currency: "货币"
case.arrows: "箭头"
case.other: "其他"
}
}
}

/// 各分类符号（常用类不放静态表，由 frequentSymbols() 生成）。
/// 顺序即键盘上的顺序：中文标点在前，西文在后。
static func symbols(in category: Category) -> [String] {
switch category {
case.frequent:
return frequentSymbols()
case.punctuation:
return [
"，", "。", "？", "！", "；", "：", "、", "·", "…", "—",
"～", "「", "」", "『", "』", "《", "》", "〈", "〉", "", "（", "）", "“", "”", "‘", "’", "﹝", "﹞", "﹙",
"﹚", "﹛", "﹜", ",", ".", "?", "!", ";", ":", "'",
"\"", "(", ")", "[", "]", "{", "}", "<", ">", "/",
"\\", "|", "-", "_", "~", "^", "`",
]
case.math:
return [
"+", "−", "×", "÷", "=", "≠", "≈", "≤", "≥", "±",
"%", "‰", "√", "∞", "∑", "∏", "∫", "∂", "π", "°",
"℃", "℉", "½", "¼", "¾", "⅓", "⅔", "²", "³", "¹",
"₀", "₁", "₂", "∝", "∈", "∉", "∩", "∪", "⊂", "⊃",
"∠", "⊥", "∥", "△", "○", "□", "◇", "∴", "∵", "∅",
]
case.currency:
return [
"¥", "$", "€", "£", "¢", "₽", "₩", "₹", "₺", "₴",
"₫", "฿", "₱", "₦", "₲", "₡", "₸", "₮", "₼", "₾",
"₪", "₭", "₯", "₰", "₳", "₠", "₢", "₣", "₤", "₧",
]
case.arrows:
return [
"←", "→", "↑", "↓", "↔", "↕", "⇐", "⇒", "⇑", "⇓",
"⇔", "↖", "↗", "↘", "↙", "↩", "↪", "↵", "➔", "➜",
"▲", "▼", "◀", "▶", "△", "▽", "◁", "▷", "◆", "◇",
]
case.other:
return [
"@", "#", "&", "*", "§", "¶", "†", "‡", "•", "◦",
"★", "☆", "♠", "♣", "♥", "♦", "♪", "♫", "☀", "☁",
"☂", "☃", "✓", "✗", "✔", "✘", "©", "®", "™", "′",
"″", "♀", "♂", "⚠", "☎", "✉", "⌘", "⌥", "⇧", "⌫",
]
}
}

/// 没用过任何符号时的常用置顶：中文写作最常用的标点与单位。
static let defaultFrequent: [String] = [
"，", "。", "？", "！", "、", "：", "；", "“", "”", "《",
"》", "…", "—", "·", "（", "）", "¥", "%", "°", "℃", "_", "^",
]

// MARK: - 使用记录与常用置顶

static let usageKey = "symbolUsage"
static let categoryKey = "symbolCategory"
/// 常用页最多展示多少个（两行半多一点，再多就失去置顶意义）。
static let frequentLimit = 30

private struct Usage: Codable {
var count: Int
var lastUsed: Double
}

static var defaults: UserDefaults {
UserDefaults(suiteName: KeyboardAppearance.appGroup) ?? .standard
}

private static func loadUsage(from defaults: UserDefaults) -> [String: Usage] {
guard let data = defaults.data(forKey: usageKey),
let decoded = try? JSONDecoder().decode([String: Usage].self, from: data)
else { return [:]}
return decoded
}

/// 记录一次符号上屏。只记符号本身与次数/时间，不记上下文。
static func recordUse(_ symbol: String, defaults: UserDefaults = SymbolCatalog.defaults,
now: Date = Date()) {
var usage = loadUsage(from: defaults)
var entry = usage[symbol] ?? Usage(count: 0, lastUsed: 0)
entry.count += 1
entry.lastUsed = now.timeIntervalSince1970
usage[symbol] = entry
if let data = try? JSONEncoder().encode(usage) {
defaults.set(data, forKey: usageKey)
}
}

/// 常用置顶：用过的按次数降序、同次数最近用的在前；
/// 不足 limit 时用默认常用补齐（不重复）。坏数据/未知符号照常排，
/// 因为记录只来自键盘自己上屏的符号。
static func frequentSymbols(defaults: UserDefaults = SymbolCatalog.defaults,
limit: Int = frequentLimit) -> [String] {
let usage = loadUsage(from: defaults)
let used = usage
.sorted { a, b in
if a.value.count != b.value.count { return a.value.count > b.value.count}
if a.value.lastUsed != b.value.lastUsed { return a.value.lastUsed > b.value.lastUsed}
return a.key < b.key
}
.map(\.key)
var result: [String] = []
for symbol in used + defaultFrequent where !result.contains(symbol) {
result.append(symbol)
if result.count >= limit { break}
}
return result
}

static func usageCount(defaults: UserDefaults = SymbolCatalog.defaults) -> Int {
loadUsage(from: defaults).values.reduce(0) { $0 + $1.count}
}

static func clearUsage(defaults: UserDefaults = SymbolCatalog.defaults) {
defaults.removeObject(forKey: usageKey)
}

/// 上次停留的分类（键盘重开符号页时回到原分类）；未知值回落常用。
static var lastCategory: Category {
get {
Category(rawValue: defaults.string(forKey: categoryKey) ?? "") ?? .frequent
}
set {
defaults.set(newValue.rawValue, forKey: categoryKey)
}
}
}
