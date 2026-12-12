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

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;
use std::ptr;

use bamboo_slip::FontLibrary;
use qingjian_core::{Candidate, Engine, Language};
use qingjian_dictionary::Dictionary;
use qingjian_learning::FrequencyLearner;
use qingjian_lm::BigramModel;
use qingjian_translate::Glossary;

pub struct State {
    engine: Engine,
    /// 译词开关（默认开）。关时不 annotate，候选不带译文。
    gloss_enabled: bool,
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
    unsafe { CStr::from_ptr(p) }.to_str().ok().map(|s| s.to_owned())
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

fn create(
    dict_path: &str,
    lm_path: Option<&str>,
    learn_dir: Option<&str>,
) -> *mut State {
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
        }
    }
    let mut state = State {
        engine,
        gloss_enabled: true,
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
    match Glossary::from_path(Language::English, Path::new(&path)) {
        Ok(glossary) => {
            state.engine.set_translator(Box::new(glossary));
            state.refresh();
            1
        }
        Err(_) => 0,
    }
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
