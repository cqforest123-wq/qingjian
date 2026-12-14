//! iOS 键盘扩展的 Rust 侧：把 qingjian-core 引擎包成 C ABI，供 Swift 壳调用。
//!
//! 照 Android `apps/android/core` 的装配与会话操作接（`assemble` +
//! `Session::push` / `select`），不重写引擎。P1 只做拼音打字 + 候选 + 上屏；
//! P2 接拼音核心：全拼 / 简拼 / 整句（引擎已有，FFI 只负责透传与验证）、
//! 基础纠错（拼写纠错，引擎默认开）、本地习惯学习（`FrequencyLearner`，
//! 落盘到 App Group 共享目录；读不到 / 写不进时退回只在内存里学，不崩）、
//! 退格 / 光标（`move_cursor_left/right`、`delete_syllable_backward`）。
//!
//! 数据：A 档 `dict.qj`（15 MB，mmap）+ `lm-top8.qj`（8.1 MB，mmap）
//! + 译词表 `glossary-en.qj`（15 MB，mmap，`qj_load_glossary` 后装）。
//! 三个文件都走 mmap，只算被摸过的页；常驻含义见 `apps/ios/README.md`。
//!
//! 译词（0.2.0）：候选旁显示英文释义（`qj_candidate_gloss`），点译词
//! 上屏英文（`qj_select_gloss`，走引擎 `commit_translation`，学习与拼音
//! 消耗和选中文候选一致）。`qj_set_gloss_enabled` 开关，默认开。
//!
//! 译词二期（0.3.0）：长按候选看全部释义（最多两条，带词性与英文音标，
//! `qj_candidate_gloss_detail` / `qj_select_gloss_sense`；音标来自随包
//! `english-ipa.qj`，`qj_load_pronunciations` 装入，mmap）；例句（0.3.8）：
//! 详情带 Tatoeba 中英例句对（随包 `examples-en.qj`，`qj_load_examples`
//! 懒装，mmap，CC BY 2.0 FR 署名在主 App 数据来源页）；个人词库
//! （`qj_load_glossary_layered` 把用户自加词条叠在随包表上、优先显示，
//! 主 App 用 `qj_personal_*` 增删查，键盘出现时 `qj_reload_personal_glossary`
//! 重读文件）。
//!
//! 模糊音（0.3.12）：`qj_set_fuzzy` 按 `FuzzyRules::NAMES` 位序设置九条规则，
//! 缺省全关；改动后立即重查当前拼音，模糊候选仍排在精确候选之后。
//!
//! 双拼（0.3.13）：`qj_set_shuangpin` 按编号选方案（0 全拼，1 小鹤，
//! 2 自然码，3 智能 ABC，4 小浪，5 首道，6 拼音加加；未知编号回落全拼）。
//! 微软 / 搜狗 / 紫光三套的 ing 在 `;` 键上，iOS 26 键键盘组句中打不出
//! 分号，故不在 iOS 提供；引擎本身九套齐全，桌面端可用。
//!
//! 简繁输出（0.3.14）：`qj_set_traditional` 按编号选字形（0 简体，
//! 1 繁体台湾，2 繁体香港，3 通用繁体；未知编号回落简体）。转换只发生在
//! 候选出 Core 时，词库与学习数据仍是简体（见 core 的 `traditional`）。

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;
use std::ptr;

use std::collections::HashSet;

use bamboo_slip::FontLibrary;
use qingjian_core::{
    Candidate, Engine, FuzzyRules, Language, Sense, ShuangpinScheme, TraditionalVariant,
    Translation,
};
use qingjian_dictionary::{Dictionary, WordList};
use qingjian_learning::{FrequencyLearner, VocabularyBook};
use qingjian_lm::BigramModel;
use qingjian_translate::{Glossary, LayeredTranslator, PersonalGlossary};

/// 按词库词条排序索引返回每日一词数据；同一词库与索引结果固定。
#[unsafe(no_mangle)]
pub extern "C" fn qj_daily_glossary_entry(
    glossary_path: *const c_char,
    ipa_path: *const c_char,
    examples_path: *const c_char,
    index: usize,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(glossary_path) = cstr_to_string(glossary_path) else {
        return 0;
    };
    let Ok(glossary) = Glossary::from_path(Language::English, &glossary_path) else {
        return 0;
    };
    let count = glossary.len();
    let Some((word, translation)) = glossary.entry_at(index % count.max(1)) else {
        return 0;
    };
    let Some(sense) = translation.senses().first() else {
        return 0;
    };
    let ipa = cstr_to_string(ipa_path)
        .and_then(|p| WordList::pronunciations_from_path(p).ok())
        .and_then(|list| list.pronunciation(&sense.text).map(str::to_owned))
        .unwrap_or_default();
    let example = cstr_to_string(examples_path)
        .and_then(|p| WordList::examples_from_path(p).ok())
        .and_then(|list| {
            list.example(word, &sense.text)
                .map(|(a, b)| (a.to_owned(), b.to_owned()))
        });
    let (target, source) = example.unwrap_or_default();
    let pos = sense.part_of_speech.map_or("", |p| p.abbreviation());
    copy_out(
        &format!("{word}\t{}\t{}\t{ipa}\t{target}\t{source}", sense.text, pos),
        buf,
        buf_len,
    )
}

pub struct State {
    engine: Engine,
    /// 译词开关（默认开）。关时不 annotate，候选不带译文。
    gloss_enabled: bool,
    /// 模糊音规则，位序与 `FuzzyRules::NAMES` 一致，缺省全关。
    fuzzy_mask: u32,
    /// 双拼方案编号（见 `qj_set_shuangpin`），0 为全拼，缺省全拼。
    shuangpin_code: u32,
    /// 简繁输出编号（见 `qj_set_traditional`），0 为简体，缺省简体。
    traditional_code: u32,
    /// 随包译词表路径（重读个人词库时重建分层译者用）。
    glossary_path: Option<String>,
    /// 个人词库文件路径（App Group 共享目录里的 `user-glossary-en.tsv`）。
    personal_path: Option<String>,
    /// 个人词库里现有的词（详情面板标「个人词库」用，装载/重读时刷新）。
    personal_words: HashSet<String>,
    /// 例句表（`examples-en.qj`，mmap，首次看详情时懒装）。没装或查不到
    /// 就如实标注暂无例句，不编造。
    examples: Option<WordList>,
    candidates: Vec<Candidate>,
    preedit: String,
    /// 光标在拼音行（`preedit`）里的字符下标（见 `Query::marked_cursor`）。
    cursor: usize,
    last_commit: String,
}

impl State {
    fn refresh(&mut self) {
        if self.engine.composition().is_empty() {
            self.candidates.clear();
            self.preedit.clear();
            self.cursor = 0;
            return;
        }
        match self.engine.query() {
            Ok(query) => {
                self.preedit = query.marked_text();
                self.cursor = query.marked_cursor();
                let mut items = query.candidates.items;
                items.truncate(10);
                if self.gloss_enabled {
                    let mut list = qingjian_core::CandidateList { items };
                    self.engine.annotate(&mut list);
                    items = list.items;
                }
                self.candidates = items;
            }
            Err(_) => {
                self.preedit = self.engine.composition().text().to_owned();
                // 兜底拼音行就是原始缓冲区，字节下标即字符下标。
                self.cursor = self.engine.composition().cursor();
                self.candidates.clear();
            }
        }
    }
}

fn copy_out(s: &str, buf: *mut c_char, buf_len: usize) -> usize {
    let bytes = s.as_bytes();
    let need = bytes.len();
    if buf.is_null() || buf_len == 0 {
        return need;
    }
    let n = need.min(buf_len - 1);
    unsafe {
        ptr::copy_nonoverlapping(bytes.as_ptr(), buf as *mut u8, n);
        *buf.add(n) = 0;
    }
    need
}

fn cstr_to_string(p: *const c_char) -> Option<String> {
    if p.is_null() {
        return None;
    }
    unsafe { CStr::from_ptr(p) }
        .to_str()
        .ok()
        .map(|s| s.to_owned())
}

fn state_mut(p: &*mut State) -> Option<&mut State> {
    if p.is_null() {
        return None;
    }
    unsafe { p.as_mut() }
}

/// 读学习数据：读不了（文件损坏、目录不可读）就退回只在内存里学，
/// 不拿空表覆盖用户文件、不让建引擎失败（照 Android `load_learner`）。
fn load_learner(dir: &str) -> FrequencyLearner {
    let path = Path::new(dir).join("user.tsv");
    match FrequencyLearner::from_path(&path) {
        Ok(learner) => learner,
        Err(_) => FrequencyLearner::default(),
    }
}

fn create(dict_path: &str, lm_path: Option<&str>, learn_dir: Option<&str>) -> *mut State {
    let dictionary = match Dictionary::from_path(Path::new(dict_path)) {
        Ok(d) => d,
        Err(_) => return ptr::null_mut(),
    };
    let mut engine = Engine::new(dictionary);
    if let Some(lm_path) = lm_path {
        if let Ok(model) = BigramModel::from_path(Path::new(lm_path)) {
            engine = engine.with_language_model(Box::new(model));
        }
    }
    if let Some(dir) = learn_dir {
        if !dir.is_empty() {
            engine = engine.with_learner(Box::new(load_learner(dir)));
            // 生词标记的依据：译词看过几轮记在学习目录 user-vocab.tsv，
            // 与桌面端同一格式；不装追踪器时 fresh 恒为 false。
            engine = engine.with_vocabulary_tracker(Box::new(VocabularyBook::open(
                Path::new(dir).join("user-vocab.tsv"),
            )));
        }
    }
    let mut state = State {
        engine,
        gloss_enabled: true,
        fuzzy_mask: 0,
        shuangpin_code: 0,
        traditional_code: 0,
        glossary_path: None,
        personal_path: None,
        personal_words: HashSet::new(),
        examples: None,
        candidates: Vec::new(),
        preedit: String::new(),
        cursor: 0,
        last_commit: String::new(),
    };
    state.refresh();
    Box::into_raw(Box::new(state))
}

static VERSION: &[u8] = b"qingjian-ios-p2\0";

/// 版本串（静态，不用释放）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_version() -> *const c_char {
    VERSION.as_ptr() as *const c_char
}

/// 建引擎。`dict_path` 必须给；`lm_path` 为空或打不开时退回只用词库词频整句
/// （B 档兜底）。学习只在内存里（不落盘）。失败返回空指针。
#[unsafe(no_mangle)]
pub extern "C" fn qj_create(dict_path: *const c_char, lm_path: *const c_char) -> *mut State {
    let dict_path = match cstr_to_string(dict_path) {
        Some(p) => p,
        None => return ptr::null_mut(),
    };
    let lm_path = cstr_to_string(lm_path);
    create(&dict_path, lm_path.as_deref(), None)
}

/// 建引擎（带学习目录）。`learn_dir` 为空时与 `qj_create` 相同；
/// 否则从 `<learn_dir>/user.tsv` 读学习数据，读不了退回只在内存里学。
/// 学习数据由 `qj_flush` 落盘。失败返回空指针。
#[unsafe(no_mangle)]
pub extern "C" fn qj_create_with_learn_dir(
    dict_path: *const c_char,
    lm_path: *const c_char,
    learn_dir: *const c_char,
) -> *mut State {
    let dict_path = match cstr_to_string(dict_path) {
        Some(p) => p,
        None => return ptr::null_mut(),
    };
    let lm_path = cstr_to_string(lm_path);
    let learn_dir = cstr_to_string(learn_dir);
    create(&dict_path, lm_path.as_deref(), learn_dir.as_deref())
}

#[unsafe(no_mangle)]
pub extern "C" fn qj_destroy(state: *mut State) {
    if !state.is_null() {
        unsafe {
            drop(Box::from_raw(state));
        }
    }
}

/// 把学习数据与输入日志落盘。壳在每次上屏后与键盘收起时调；
/// 落盘失败只记日志、不返回错误、不影响输入。
#[unsafe(no_mangle)]
pub extern "C" fn qj_flush(state: *mut State) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    state.engine.flush_learning();
}

/// 候选排序学习开关（0.3.18）：关掉后不再记词频 / 用户词 / 个人 n-gram /
/// 敲错表，已学的照常参与排序（引擎 `set_learning` 语义）；壳把偏好存
/// App Group defaults，键盘每次出现时同步。没开完全访问时键盘读不到
/// 共享偏好，开关传不过去——主 App 文案如实说明。
#[unsafe(no_mangle)]
pub extern "C" fn qj_set_learning(state: *mut State, enabled: u8) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    state.engine.set_learning(enabled != 0);
}

/// 清空全部候选排序学习记录（0.3.18）：内存各表立刻清、空表落盘，
/// 重启不会回来。个人词库（译词）与生词本不在此列。
/// 另一进程（键盘扩展）内存里还有旧表：壳用 App Group 里的清零代次
/// 通知它在下次出现时同样清内存，免得它下次落盘把旧数据写回来。
#[unsafe(no_mangle)]
pub extern "C" fn qj_clear_learning(state: *mut State) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    state.engine.clear_learning();
    state.engine.flush_learning();
    state.refresh();
}

/// 喂一个字符（Unicode 标量值）。返回 1 表示已收下。
#[unsafe(no_mangle)]
pub extern "C" fn qj_push(state: *mut State, ch: u32) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(c) = char::from_u32(ch) else {
        return 0;
    };
    state.last_commit.clear();
    state.engine.push(c);
    state.refresh();
    1
}

/// 退格。返回 1 表示引擎正在组句、本次退格由引擎吃掉；
/// 返回 0 表示没在组句，壳应直接在文档里删一个字符。
#[unsafe(no_mangle)]
pub extern "C" fn qj_backspace(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.composition().is_empty() {
        return 0;
    }
    if state.engine.composition().cursor() == 0 {
        state.engine.move_cursor_end();
    }
    state.last_commit.clear();
    state.engine.backspace();
    state.refresh();
    1
}

/// 长按退格：删光标前一整个音节。返回 1 表示删掉了；
/// 返回 0 表示没在组句，壳应直接在文档里删一个字符。
#[unsafe(no_mangle)]
pub extern "C" fn qj_delete_syllable(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.composition().is_empty() {
        return 0;
    }
    state.last_commit.clear();
    if state.engine.delete_syllable_backward() {
        state.refresh();
        1
    } else {
        0
    }
}

/// 光标左移一格（组句内）。返回 1 表示移了。
#[unsafe(no_mangle)]
pub extern "C" fn qj_cursor_left(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.move_cursor_left() {
        state.refresh();
        1
    } else {
        0
    }
}

/// 光标右移一格（组句内）。返回 1 表示移了。
#[unsafe(no_mangle)]
pub extern "C" fn qj_cursor_right(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.move_cursor_right() {
        state.refresh();
        1
    } else {
        0
    }
}

/// 光标在拼音行（`qj_preedit` 返回的串）里的字符下标。
#[unsafe(no_mangle)]
pub extern "C" fn qj_cursor(state: *mut State) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    state.cursor
}

/// 选第 `index` 个候选，上屏。返回 1 表示有上屏文字（读 `qj_last_commit`）。
/// 注意：选中的是前缀词时引擎会先 hold 住（`last_commit` 为空串），
/// 剩余拼音继续组句；整句在之后空格或选整句候选时一次上屏。
#[unsafe(no_mangle)]
pub extern "C" fn qj_select(state: *mut State, index: usize) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(candidate) = state.candidates.get(index).cloned() else {
        return 0;
    };
    let commit = state.engine.commit(&candidate);
    state.refresh();
    state.last_commit = commit;
    1
}

/// 空格：正在组句就上屏首选（返回 1，读 `qj_last_commit`）；
/// 没在组句返回 0，壳自己插一个空格。
#[unsafe(no_mangle)]
pub extern "C" fn qj_space(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.composition().is_empty() || state.candidates.is_empty() {
        return 0;
    }
    qj_select(state, 0)
}

/// 回车：敲的拼音原样上屏。返回 1 表示有上屏文字（读 `qj_last_commit`）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_commit_raw(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.engine.composition().is_empty() {
        return 0;
    }
    let raw = state.engine.take_raw();
    state.refresh();
    state.last_commit = raw;
    1
}

/// 是否正在组句（拼音行非空）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_is_composing(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    u8::from(!state.engine.composition().is_empty())
}

/// 丢掉组句（输入框换了或键盘收起时调）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_reset(state: *mut State) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    state.last_commit.clear();
    state.engine.clear();
    state.refresh();
}

/// 拼音行（`buf` 为空时只返回需要的字节数，不含结尾零）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_preedit(state: *mut State, buf: *mut c_char, buf_len: usize) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    copy_out(&state.preedit.clone(), buf, buf_len)
}

/// 候选个数。
#[unsafe(no_mangle)]
pub extern "C" fn qj_candidate_count(state: *mut State) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    state.candidates.len()
}

/// 第 `index` 个候选的上屏文本（`buf` 为空时只返回需要的字节数）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_candidate(
    state: *mut State,
    index: usize,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(text) = state.candidates.get(index).map(|c| c.text.clone()) else {
        return 0;
    };
    copy_out(&text, buf, buf_len)
}

/// 最近一次上屏的文字（`buf` 为空时只返回需要的字节数）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_last_commit(state: *mut State, buf: *mut c_char, buf_len: usize) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    copy_out(&state.last_commit.clone(), buf, buf_len)
}

/// 按当前记录的路径（重）装译者：有个人词库路径就分层（个人优先），
/// 没有就只装随包表。随包表打不开返回 0 且不动现有译者。
fn install_translator(state: &mut State) -> u8 {
    let Some(path) = state.glossary_path.clone() else {
        return 0;
    };
    let Ok(glossary) = Glossary::from_path(Language::English, Path::new(&path)) else {
        return 0;
    };
    match &state.personal_path {
        Some(personal_path) => {
            let personal = PersonalGlossary::open(Language::English, personal_path);
            state.personal_words = personal
                .entries()
                .iter()
                .map(|(word, _)| (*word).to_owned())
                .collect();
            state
                .engine
                .set_translator(Box::new(LayeredTranslator::new(glossary, personal)));
        }
        None => {
            state.personal_words.clear();
            state.engine.set_translator(Box::new(glossary));
        }
    }
    state.refresh();
    1
}

/// 装英文译词表（`glossary-en.qj`，mmap 零拷贝）。建引擎后调一次；
/// 成功返回 1，文件打不开返回 0（译词只是没有，不影响打字）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_load_glossary(state: *mut State, glossary_path: *const c_char) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(path) = cstr_to_string(glossary_path) else {
        return 0;
    };
    state.glossary_path = Some(path);
    state.personal_path = None;
    install_translator(state)
}

/// 装英文译词表 + 个人词库：个人词条（用户自加，`user-glossary-en.tsv`）
/// 叠在随包表上面、优先显示。个人文件不存在就从空开始（主 App 增词时建）。
/// 成功返回 1，随包表打不开返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_load_glossary_layered(
    state: *mut State,
    glossary_path: *const c_char,
    personal_path: *const c_char,
) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(path) = cstr_to_string(glossary_path) else {
        return 0;
    };
    state.glossary_path = Some(path);
    state.personal_path = cstr_to_string(personal_path).filter(|p| !p.is_empty());
    install_translator(state)
}

/// 重读个人词库文件（主 App 改完，键盘每次出现时调）。没装过分层译词
/// 或随包表打不开返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_reload_personal_glossary(state: *mut State) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    if state.personal_path.is_none() {
        return 0;
    }
    install_translator(state)
}

/// 装英文音标表（`english-ipa.qj`，mmap），并打开译词音标显示：
/// 长按候选的详情里，单条英文词释义带 `/həˈloʊ/` 这样的音标。
/// 成功返回 1，文件打不开返回 0（只是没音标，不影响译词）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_load_pronunciations(state: *mut State, ipa_path: *const c_char) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(path) = cstr_to_string(ipa_path) else {
        return 0;
    };
    match WordList::pronunciations_from_path(Path::new(&path)) {
        Ok(table) => {
            state.engine.set_english_pronunciations(Some(table));
            state.engine.set_show_english_pronunciation(true);
            state.refresh();
            1
        }
        Err(_) => 0,
    }
}

/// 装例句表（`examples-en.qj`，mmap）：长按候选详情里给英文译词配
/// Tatoeba 中英例句对。成功返回 1，文件打不开返回 0（只是没例句，
/// 面板如实标注暂无，不影响译词）。Swift 侧首次看详情时懒装。
#[unsafe(no_mangle)]
pub extern "C" fn qj_load_examples(state: *mut State, examples_path: *const c_char) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(path) = cstr_to_string(examples_path) else {
        return 0;
    };
    match WordList::examples_from_path(Path::new(&path)) {
        Ok(table) => {
            state.examples = Some(table);
            1
        }
        Err(_) => 0,
    }
}

/// 按中文词和英文释义精确查询例句，返回 `英文例句\t中文译文`；无匹配时为空串。
/// 例句表由 Swift 在主 App 导出时懒装，键盘不会调用此接口。
#[unsafe(no_mangle)]
pub extern "C" fn qj_wordbook_example(
    state: *mut State,
    chinese: *const c_char,
    english: *const c_char,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let (Some(chinese), Some(english)) = (cstr_to_string(chinese), cstr_to_string(english)) else {
        return copy_out("", buf, buf_len);
    };
    let example = state
        .examples
        .as_ref()
        .and_then(|table| table.example(&chinese, &english));
    let text = example.map_or_else(String::new, |(en, zh)| format!("{en}\t{zh}"));
    copy_out(&text, buf, buf_len)
}

/// 译词开关（1 开 / 0 关，默认开）。关时候选不再带译文。
#[unsafe(no_mangle)]
pub extern "C" fn qj_set_gloss_enabled(state: *mut State, enabled: u8) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    state.gloss_enabled = enabled != 0;
    state.refresh();
}

/// 设置模糊音规则。bit0..bit8 依次为 z_zh、c_ch、s_sh、n_l、f_h、l_r、
/// an_ang、en_eng、in_ing；未知高位忽略。改动后立即重查当前拼音。
#[unsafe(no_mangle)]
pub extern "C" fn qj_set_fuzzy(state: *mut State, mask: u32) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    let rules = FuzzyRules {
        z_zh: mask & (1 << 0) != 0,
        c_ch: mask & (1 << 1) != 0,
        s_sh: mask & (1 << 2) != 0,
        n_l: mask & (1 << 3) != 0,
        f_h: mask & (1 << 4) != 0,
        l_r: mask & (1 << 5) != 0,
        an_ang: mask & (1 << 6) != 0,
        en_eng: mask & (1 << 7) != 0,
        in_ing: mask & (1 << 8) != 0,
    };
    state.engine.set_fuzzy(rules);
    state.fuzzy_mask = mask & 0x1ff;
    state.refresh();
}

/// 回读当前模糊音规则位掩码；空指针返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_fuzzy_mask(state: *mut State) -> u32 {
    state_mut(&state).map_or(0, |state| state.fuzzy_mask)
}

/// 双拼方案编号到引擎方案的映射。微软 / 搜狗 / 紫光的 ing 在 `;` 键上，
/// iOS 26 键键盘组句中打不出分号，不提供；未知编号回落全拼（`None`）。
fn shuangpin_scheme(code: u32) -> Option<ShuangpinScheme> {
    match code {
        1 => Some(ShuangpinScheme::Xiaohe),
        2 => Some(ShuangpinScheme::Ziranma),
        3 => Some(ShuangpinScheme::Abc),
        4 => Some(ShuangpinScheme::Xiaolang),
        5 => Some(ShuangpinScheme::Shoudao),
        6 => Some(ShuangpinScheme::Jiajia),
        _ => None,
    }
}

/// 设置双拼方案：0 全拼（关），1 小鹤，2 自然码，3 智能 ABC，4 小浪，
/// 5 首道，6 拼音加加；未知编号回落全拼。改动后立即重查当前输入。
#[unsafe(no_mangle)]
pub extern "C" fn qj_set_shuangpin(state: *mut State, code: u32) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    let scheme = shuangpin_scheme(code);
    state.engine.set_shuangpin(scheme);
    state.shuangpin_code = if scheme.is_some() { code } else { 0 };
    state.refresh();
}

/// 回读当前双拼方案编号（0 全拼）；空指针返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_shuangpin_code(state: *mut State) -> u32 {
    state_mut(&state).map_or(0, |state| state.shuangpin_code)
}

/// 简繁输出编号到引擎变体的映射，与桌面端设置顺序一致
/// （`TraditionalVariant::ALL`）；未知编号回落简体。
fn traditional_variant(code: u32) -> TraditionalVariant {
    match code {
        1 => TraditionalVariant::Taiwan,
        2 => TraditionalVariant::Hongkong,
        3 => TraditionalVariant::Standard,
        _ => TraditionalVariant::Off,
    }
}

/// 设置简繁输出：0 简体（关），1 繁体台湾，2 繁体香港，3 通用繁体；
/// 未知编号回落简体。候选与上屏文本换成繁体，词库与学习数据仍是简体，
/// 改回简体后已学到的照样管用。改动后立即重查当前输入。
#[unsafe(no_mangle)]
pub extern "C" fn qj_set_traditional(state: *mut State, code: u32) {
    let Some(state) = state_mut(&state) else {
        return;
    };
    let variant = traditional_variant(code);
    state.engine.set_traditional(variant);
    state.traditional_code = if variant == TraditionalVariant::Off { 0 } else { code };
    state.refresh();
}

/// 回读当前简繁输出编号（0 简体）；空指针返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_traditional_code(state: *mut State) -> u32 {
    state_mut(&state).map_or(0, |state| state.traditional_code)
}

/// 第 `index` 个候选的英文译词（首条释义的译文，如 `hello`，不带词性——
/// 候选格窄，词性前缀会把英文截没；没译词返回空串）。
/// `buf` 为空时只返回需要的字节数。
#[unsafe(no_mangle)]
pub extern "C" fn qj_candidate_gloss(
    state: *mut State,
    index: usize,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let text = state
        .candidates
        .get(index)
        .and_then(|c| c.translation.as_ref())
        .and_then(|t| t.senses().first())
        .map(|sense| sense.text.clone())
        .unwrap_or_default();
    copy_out(&text, buf, buf_len)
}

/// 点译词：上屏第 `index` 个候选的英文译文（首条释义，不带词性），
/// 结束/推进当前组合，学习与拼音消耗和选中文候选一致。
/// 返回 1 表示有上屏文字（读 `qj_last_commit`）；没译词返回 0 且不动组合。
#[unsafe(no_mangle)]
pub extern "C" fn qj_select_gloss(state: *mut State, index: usize) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(candidate) = state.candidates.get(index).cloned() else {
        return 0;
    };
    let Some(commit) = state.engine.commit_translation(&candidate, 0) else {
        return 0;
    };
    state.refresh();
    state.last_commit = commit;
    1
}

/// 第 `index` 个候选的全部释义详情（长按候选的详情面板用）。
/// 格式：第一行 `候选词\t个人词库标记(0/1)`，之后每条释义一行
/// `词性缩写\t英文译文\t音标\t生词标记(0/1)\t例句(学习语言)\t例句译文(中文)`
/// （没有的字段留空；最多两条，按常用程度排序）。例句来自随包
/// `examples-en.qj`（Tatoeba 中英句对，CC BY 2.0 FR，`qj_load_examples`
/// 懒装；生成与匹配规则见 tools/corpus/examples_en.py）：按中文词+译词
/// 查，查不到两列留空，详情面板据此如实标注暂无，不编造。
/// 没译词返回空串。`buf` 为空时只返回需要的字节数。
#[unsafe(no_mangle)]
pub extern "C" fn qj_candidate_gloss_detail(
    state: *mut State,
    index: usize,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(candidate) = state.candidates.get(index) else {
        return copy_out("", buf, buf_len);
    };
    let Some(translation) = &candidate.translation else {
        return copy_out("", buf, buf_len);
    };
    let mut out = format!(
        "{}\t{}",
        candidate.text,
        u8::from(state.personal_words.contains(&candidate.text))
    );
    for sense in translation.senses() {
        out.push('\n');
        out.push_str(sense.part_of_speech.map_or("", |pos| pos.abbreviation()));
        out.push('\t');
        out.push_str(&sense.text);
        out.push('\t');
        out.push_str(sense.pronunciation.as_deref().unwrap_or(""));
        out.push('\t');
        out.push_str(if sense.fresh { "1" } else { "0" });
        // 例句两列：学习语言例句 + 中文译文，查不到留空。
        let example = state
            .examples
            .as_ref()
            .and_then(|table| table.example(&candidate.text, &sense.text));
        out.push('\t');
        out.push_str(example.map_or("", |(en, _)| en));
        out.push('\t');
        out.push_str(example.map_or("", |(_, zh)| zh));
    }
    copy_out(&out, buf, buf_len)
}

/// 点详情面板里的第 `sense` 条释义上屏英文（0 是第一条）。
/// 返回 1 表示有上屏文字（读 `qj_last_commit`）；没有这条释义返回 0 且不动组合。
#[unsafe(no_mangle)]
pub extern "C" fn qj_select_gloss_sense(state: *mut State, index: usize, sense: usize) -> u8 {
    let Some(state) = state_mut(&state) else {
        return 0;
    };
    let Some(candidate) = state.candidates.get(index).cloned() else {
        return 0;
    };
    let Some(commit) = state.engine.commit_translation(&candidate, sense) else {
        return 0;
    };
    state.refresh();
    state.last_commit = commit;
    1
}

/// 个人词库全部条目（主 App 列表用）：每行 `中文词\t英文译文`，按中文词排序；
/// 文件不存在返回空串。`buf` 为空时只返回需要的字节数。
#[unsafe(no_mangle)]
pub extern "C" fn qj_personal_list(
    personal_path: *const c_char,
    buf: *mut c_char,
    buf_len: usize,
) -> usize {
    let Some(path) = cstr_to_string(personal_path) else {
        return 0;
    };
    let personal = PersonalGlossary::open(Language::English, &path);
    let mut out = String::new();
    for (word, translation) in personal.entries() {
        if let Some(sense) = translation.senses().first() {
            if !out.is_empty() {
                out.push('\n');
            }
            out.push_str(word);
            out.push('\t');
            out.push_str(&sense.text);
        }
    }
    copy_out(&out, buf, buf_len)
}

/// 个人词库加/改一条（同词覆盖），立即落盘。中文或英文为空返回 0，
/// 落盘失败返回 0，成功返回 1。
#[unsafe(no_mangle)]
pub extern "C" fn qj_personal_set(
    personal_path: *const c_char,
    word: *const c_char,
    english: *const c_char,
) -> u8 {
    let (Some(path), Some(word), Some(english)) = (
        cstr_to_string(personal_path),
        cstr_to_string(word),
        cstr_to_string(english),
    ) else {
        return 0;
    };
    let word = word.trim();
    let english = english.trim();
    if word.is_empty() || english.is_empty() {
        return 0;
    }
    let mut personal = PersonalGlossary::open(Language::English, &path);
    personal.insert(
        word,
        Translation::new(
            Language::English,
            vec![Sense {
                part_of_speech: None,
                text: english.to_owned(),
                reading: None,
                pronunciation: None,
                fresh: false,
            }],
        ),
    );
    u8::from(personal.save().is_ok())
}

/// 个人词库删一条，立即落盘。删到了返回 1，没这条或落盘失败返回 0。
#[unsafe(no_mangle)]
pub extern "C" fn qj_personal_remove(personal_path: *const c_char, word: *const c_char) -> u8 {
    let (Some(path), Some(word)) = (cstr_to_string(personal_path), cstr_to_string(word)) else {
        return 0;
    };
    let mut personal = PersonalGlossary::open(Language::English, &path);
    if !personal.remove(word.trim()) {
        return 0;
    }
    u8::from(personal.save().is_ok())
}

/// iOS 字体自检：在当前进程里建 `FontLibrary::system("zh-CN")`，
/// 返回 `families=N files=M pingfang=0/1 ui=<字族名>`；失败返回 `error: ...`。
/// 返回的串用 `qj_free_string` 释放。
#[unsafe(no_mangle)]
pub extern "C" fn qj_font_self_test() -> *mut c_char {
    let text = match FontLibrary::system("zh-CN") {
        Ok(lib) => {
            let files = lib.font_files();
            let pingfang = u8::from(files.iter().any(|p| {
                p.file_name()
                    .map(|n| n.to_string_lossy().contains("PingFang"))
                    .unwrap_or(false)
            }));
            format!(
                "families={} files={} pingfang={} ui={}",
                lib.families().len(),
                files.len(),
                pingfang,
                lib.ui_family()
            )
        }
        Err(e) => format!("error: {e}"),
    };
    match CString::new(text) {
        Ok(s) => s.into_raw(),
        Err(_) => ptr::null_mut(),
    }
}

/// 释放 `qj_font_self_test` 返回的串。
#[unsafe(no_mangle)]
pub extern "C" fn qj_free_string(p: *mut c_char) {
    if !p.is_null() {
        unsafe {
            drop(CString::from_raw(p));
        }
    }
}
