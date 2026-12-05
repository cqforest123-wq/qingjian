//! P0 测量工具（本地专用，不提交）：
//!   trim <in.qj> <out.qj> <top_k>   每词只留计数最高的 top_k 个后继，重写 lm.qj
//!   eval <model.qj> <sentences.txt> 测 top-1 后继准确率（句子文件：每行一个句子，词用空格分开）
//!   stats <model.qj>                打印词数、bigram 数、各分节字节数与文件大小

use std::env;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use qingjian_core::sentence::LanguageModel;
use qingjian_format::{Container, Kind, Metadata, Writer};
use qingjian_lm::BigramModel;
use zerocopy::{FromBytes, Immutable, IntoBytes, KnownLayout};

const WORDS_TAG: [u8; 4] = *b"WORD";
const ENTRIES_TAG: [u8; 4] = *b"ENTR";
const HASH_TAG: [u8; 4] = *b"HASH";
const OFFSETS_TAG: [u8; 4] = *b"OFFS";
const SUCCESSORS_TAG: [u8; 4] = *b"SUCC";

/// CSR 里的一条后继：后词编号与 (前词, 后词) 计数。8 字节，原样落盘。
#[derive(Debug, Clone, Copy, FromBytes, IntoBytes, Immutable, KnownLayout)]
#[repr(C)]
struct Successor {
    word: u32,
    count: u32,
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().collect();
    let result = match args.get(1).map(String::as_str) {
        Some("trim") => {
            let (Some(input), Some(output), Some(top_k)) =
                (args.get(2), args.get(3), args.get(4))
            else {
                eprintln!("用法: lm-trim trim <in.qj> <out.qj> <top_k>");
                return ExitCode::from(2);
            };
            let top_k: usize = match top_k.parse() {
                Ok(n) if n >= 1 => n,
                _ => {
                    eprintln!("top_k 须为 >= 1 的整数");
                    return ExitCode::from(2);
                }
            };
            trim(Path::new(input), Path::new(output), top_k)
        }
        Some("eval") => {
            let (Some(model), Some(sentences)) = (args.get(2), args.get(3)) else {
                eprintln!("用法: lm-trim eval <model.qj> <sentences.txt>");
                return ExitCode::from(2);
            };
            eval(Path::new(model), Path::new(sentences))
        }
        Some("stats") => {
            let Some(model) = args.get(2) else {
                eprintln!("用法: lm-trim stats <model.qj>");
                return ExitCode::from(2);
            };
            stats(Path::new(model))
        }
        _ => {
            eprintln!("用法: lm-trim <trim|eval|stats> ...");
            return ExitCode::from(2);
        }
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("错误: {message}");
            ExitCode::FAILURE
        }
    }
}

fn trim(input: &Path, output: &Path, top_k: usize) -> Result<(), String> {
    let container = Container::open(input, Kind::LanguageModel).map_err(|e| e.to_string())?;
    let offsets: Vec<u32> = container
        .table::<u32>(OFFSETS_TAG)
        .map_err(|e| e.to_string())?
        .iter()
        .copied()
        .collect();
    let successors: Vec<Successor> = container
        .table::<Successor>(SUCCESSORS_TAG)
        .map_err(|e| e.to_string())?
        .iter()
        .copied()
        .collect();
    if offsets.len() < 2 {
        return Err("OFFS 分节异常：长度 < 2".to_string());
    }
    let word_count = offsets.len() - 1;
    let bigram_before = successors.len();

    let mut new_offsets: Vec<u32> = Vec::with_capacity(word_count + 1);
    let mut new_successors: Vec<Successor> = Vec::with_capacity(bigram_before);
    new_offsets.push(0);
    let mut pruned_words = 0usize;
    for word in 0..word_count {
        let start = offsets[word] as usize;
        let end = offsets[word + 1] as usize;
        if end > successors.len() || start > end {
            return Err(format!("OFFS 分节异常：词 {word} 的段越界"));
        }
        let mut segment: Vec<Successor> = successors[start..end].to_vec();
        if segment.len() > top_k {
            pruned_words += 1;
            segment.sort_by(|a, b| b.count.cmp(&a.count).then(a.word.cmp(&b.word)));
            segment.truncate(top_k);
            segment.sort_by_key(|s| s.word);
        }
        new_successors.extend_from_slice(&segment);
        new_offsets.push(new_successors.len() as u32);
    }
    let bigram_after = new_successors.len();

    let words = container.bytes(WORDS_TAG).map_err(|e| e.to_string())?;
    let entries = container.bytes(ENTRIES_TAG).map_err(|e| e.to_string())?;
    let hash = container.bytes(HASH_TAG).map_err(|e| e.to_string())?;

    let mut offs_bytes: Vec<u8> = Vec::with_capacity(new_offsets.len() * 4);
    for value in &new_offsets {
        offs_bytes.extend_from_slice(&value.to_le_bytes());
    }
    let mut succ_bytes: Vec<u8> = Vec::with_capacity(new_successors.len() * 8);
    for successor in &new_successors {
        succ_bytes.extend_from_slice(&successor.word.to_le_bytes());
        succ_bytes.extend_from_slice(&successor.count.to_le_bytes());
    }

    let mut metadata: Metadata = container.metadata().clone();
    metadata.entries = bigram_after as u64;
    metadata.generator = "qingjian-lm-trim (P0)".to_string();
    Writer::new(Kind::LanguageModel, &metadata)
        .map_err(|e| e.to_string())?
        .section(WORDS_TAG, words)
        .section(ENTRIES_TAG, entries)
        .section(HASH_TAG, hash)
        .section(OFFSETS_TAG, &offs_bytes)
        .section(SUCCESSORS_TAG, &succ_bytes)
        .write_to(output)
        .map_err(|e| e.to_string())?;

    let size_before = fs::metadata(input).map_err(|e| e.to_string())?.len();
    let size_after = fs::metadata(output).map_err(|e| e.to_string())?.len();
    // 写完立刻重读验证：能正常打开、计数一致。
    let check = BigramModel::from_path(output).map_err(|e| e.to_string())?;
    println!("words={word_count}");
    println!("bigrams: {bigram_before} -> {bigram_after} (保留 {:.1}%)", 100.0 * bigram_after as f64 / bigram_before as f64);
    println!("words_with_pruned_successors={pruned_words}");
    println!("size: {size_before} -> {size_after} bytes (保留 {:.1}%)", 100.0 * size_after as f64 / size_before as f64);
    println!("verify: word_count={} bigram_count={}", check.word_count(), check.bigram_count());
    Ok(())
}

fn eval(model_path: &Path, sentences_path: &Path) -> Result<(), String> {
    let model = BigramModel::from_path(model_path).map_err(|e| e.to_string())?;
    let text = fs::read_to_string(sentences_path).map_err(|e| e.to_string())?;
    let mut total = 0usize;
    let mut top1 = 0usize;
    let mut top3 = 0usize;
    let mut top5 = 0usize;
    let mut oov_prev = 0usize;
    let mut missing = 0usize;
    let mut sentences = 0usize;
    for line in text.lines() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        sentences += 1;
        let words: Vec<&str> = line.split_whitespace().collect();
        for pair in words.windows(2) {
            let (prev, next) = (pair[0], pair[1]);
            total += 1;
            let top = model.successors(prev, 50);
            if top.is_empty() {
                oov_prev += 1;
                continue;
            }
            match top.iter().position(|w| w == next) {
                Some(0) => {
                    top1 += 1;
                    top3 += 1;
                    top5 += 1;
                }
                Some(1) | Some(2) => {
                    top3 += 1;
                    top5 += 1;
                }
                Some(3) | Some(4) => {
                    top5 += 1;
                }
                Some(_) => {}
                None => {
                    missing += 1;
                }
            }
        }
    }
    let pct = |n: usize| {
        if total > 0 {
            100.0 * n as f64 / total as f64
        } else {
            0.0
        }
    };
    println!("sentences={sentences} pairs={total} oov_prev={oov_prev} missing_next={missing}");
    println!(
        "top1={} ({:.2}%) top3={} ({:.2}%) top5={} ({:.2}%)",
        top1,
        pct(top1),
        top3,
        pct(top3),
        top5,
        pct(top5)
    );
    Ok(())
}

fn stats(model_path: &Path) -> Result<(), String> {
    let container = Container::open(model_path, Kind::LanguageModel).map_err(|e| e.to_string())?;
    let words = container.bytes(WORDS_TAG).map_err(|e| e.to_string())?.len();
    let entries = container.bytes(ENTRIES_TAG).map_err(|e| e.to_string())?.len();
    let hash = container.bytes(HASH_TAG).map_err(|e| e.to_string())?.len();
    let offs = container.bytes(OFFSETS_TAG).map_err(|e| e.to_string())?.len();
    let succ = container.bytes(SUCCESSORS_TAG).map_err(|e| e.to_string())?.len();
    let size = fs::metadata(model_path).map_err(|e| e.to_string())?.len();
    let word_count = offs / 4 - 1;
    let bigram_count = succ / 8;
    println!("file={size} bytes");
    println!("words={word_count} bigrams={bigram_count}");
    println!("sections: WORDS={words} ENTR={entries} HASH={hash} OFFS={offs} SUCC={succ}");
    Ok(())
}
