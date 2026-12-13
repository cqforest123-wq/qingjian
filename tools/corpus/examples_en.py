#!/usr/bin/env python3
"""Tatoeba 中英句对 -> examples-en.tsv（青简译词详情例句）。

来源：ManyThings Anki 句对包 cmn-eng.zip（2026-02-13 版），数据来自
Tatoeba（tatoeba.org），许可 CC BY 2.0 FR，署名见主 App「数据来源」与
examples-en.qj 元数据。下载：https://www.manythings.org/anki/cmn-eng.zip

用法：
    pip install zhconv   # 繁转简
    python3 examples_en.py --cmn cmn.txt --glossary glossary-en.qj --out examples-en.tsv

匹配规则（宁缺毋滥）：中文句（繁转简后）含候选词（>=2 字），且英文句含
该义项译词的词形（原形或常见屈折：-s/-es/-ed/-ing/-ies 等）；每
（词, 义项）只留英文最短的一对。输出每行：
    中文词\\x01英文译词小写 \\t 英文例句\\x01中文例句
（\\x01 是字段内分隔符，例句本身不含制表符/换行，生成时已过滤。）
"""
import argparse, re, struct, sys
from collections import defaultdict

SEP = "\x01"

def read_glossary(path):
    data = open(path, "rb").read()
    section_count = struct.unpack_from("<I", data, 12)[0]
    sections = {}
    off = 32
    for _ in range(section_count):
        tag = data[off:off+4].decode("ascii")
        offset, length = struct.unpack_from("<QQ", data, off+8)
        sections[tag] = data[offset:offset+length]
        off += 24
    text = sections["TEXT"]
    entr, sens = sections["ENTR"], sections["SENS"]
    def s(start, length):
        return text[start:start+length].decode("utf-8")
    glossary = {}
    for i in range(len(entr)//12):
        ws, ss, wl, sc = struct.unpack_from("<IIHH", entr, i*12)
        word = s(ws, wl)
        senses = []
        for j in range(sc):
            ts, _rs, _ps, tl, _rl, _pl, _r = struct.unpack_from("<IIIHHHH", sens, (ss+j)*20)
            senses.append(s(ts, tl))
        glossary[word] = senses
    return glossary

def variants(token):
    """英文词的常见屈折形集合（粗糙但够用，宁缺毋滥）。"""
    out = {token}
    if token.endswith("e"):
        out.add(token[:-1] + "ing"); out.add(token + "d")
    if token.endswith("y") and len(token) > 2 and token[-2] not in "aeiou":
        out.add(token[:-1] + "ies"); out.add(token[:-1] + "ied")
    out.add(token + "s"); out.add(token + "es")
    out.add(token + "ed"); out.add(token + "ing")
    if len(token) >= 3 and token[-1] not in "aeiouwxy" and token[-2] in "aeiou" and token[-3] not in "aeiou":
        out.add(token + token[-1] + "ed"); out.add(token + token[-1] + "ing")
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cmn", required=True)
    ap.add_argument("--glossary", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    try:
        import zhconv
    except ImportError:
        sys.exit("需要 zhconv：pip install zhconv")
    glossary = read_glossary(args.glossary)
    # 只收 >=2 字词、义项为纯英文词/短语且每个词 >=3 字母
    senses_by_word = {}
    for word, senses in glossary.items():
        if len(word) < 2 or not all("\u4e00" <= c <= "\u9fff" for c in word):
            continue
        good = []
        for sense in senses:
            tokens = sense.lower().split()
            if tokens and all(re.fullmatch(r"[a-z][a-z'-]*", t) and len(t) >= 3 for t in tokens):
                good.append((sense.lower(), [variants(t) for t in tokens]))
        if good:
            senses_by_word[word] = good
    print(f"glossary {len(glossary)} 词，可匹配 {len(senses_by_word)} 词", file=sys.stderr)

    best = {}  # (word, sense) -> (en_len, en, zh)
    pairs = kept = 0
    for line in open(args.cmn, encoding="utf-8"):
        fields = line.rstrip("\n").split("\t")
        if len(fields) < 2:
            continue
        en, zh = fields[0].strip(), fields[1].strip()
        pairs += 1
        if not (3 <= len(en) <= 80 and 2 <= len(zh) <= 40):
            continue
        if "\t" in en or "\t" in zh or SEP in en or SEP in zh:
            continue
        zh_s = zhconv.convert(zh, "zh-cn")
        en_tokens = set(re.findall(r"[a-z][a-z'-]*", en.lower()))
        if not en_tokens:
            continue
        kept += 1
        # 中文句所有 2..6 字子串查词表
        seen_words = set()
        for n in range(2, 7):
            for i in range(len(zh_s) - n + 1):
                sub = zh_s[i:i+n]
                if sub in senses_by_word and sub not in seen_words:
                    seen_words.add(sub)
        for word in seen_words:
            for sense, token_variants in senses_by_word[word]:
                if all(en_tokens & v for v in token_variants):
                    key = (word, sense)
                    if key not in best or len(en) < best[key][0]:
                        best[key] = (len(en), en, zh_s)
    print(f"句对 {pairs}，长度过滤后 {kept}，匹配到 {len(best)} 条（词,义项）", file=sys.stderr)
    words = {w for w, _ in best}
    print(f"覆盖中文词 {len(words)} 个", file=sys.stderr)
    with open(args.out, "w", encoding="utf-8") as f:
        f.write("# 青简英文例句表：Tatoeba 中英句对（CC BY 2.0 FR，tatoeba.org），\n")
        f.write("# 经 ManyThings Anki 句对包 cmn-eng（2026-02-13）取得，繁转简后按\n")
        f.write("# 「中文句含词 + 英文句含译词词形」匹配 glossary-en 生成，见 tools/corpus/examples_en.py。\n")
        for (word, sense), (_l, en, zh) in sorted(best.items()):
            f.write(f"{word}{SEP}{sense}\t{en}{SEP}{zh}\n")

if __name__ == "__main__":
    main()
