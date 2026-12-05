//! iOS 键盘扩展的 Rust 侧：把 qingjian-core 引擎包成 C ABI，供 Swift 壳调用。
//!
//! 照 Android `apps/android/core` 的装配与会话操作接（`assemble` +
//! `Session::push` / `select`），不重写引擎。P1 只做拼音打字 + 候选 + 上屏；
//! 学习、纠错细节、整句以外的能力是 P2 的事。
//!
//! 数据：A 档 `dict.qj`（15 MB，mmap）+ `lm-top8.qj`（8.1 MB，mmap）。
//! 两个文件都走 mmap，只算被摸过的页；常驻含义见 `apps/ios/README.md`。

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;
use std::ptr;

use bamboo_slip::FontLibrary;
use qingjian_core::{Candidate, Engine};
use qingjian_dictionary::Dictionary;
use qingjian_lm::BigramModel;

pub struct State {
    engine: Engine,
    candidates: Vec<Candidate>,
    preedit: String,
    last_commit: String,
}

impl State {
    fn refresh(&mut self) {
        if self.engine.composition().is_empty() {
            self.candidates.clear();
            self.preedit.clear();
            return;
        }
        match self.engine.query() {
            Ok(query) => {
                self.preedit = query.marked_text();
                let mut items = query.candidates.items;
                items.truncate(10);
                self.candidates = items;
            }
            Err(_) => {
                self.preedit = self.engine.composition().text().to_owned();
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

static VERSION: &[u8] = b"qingjian-ios-p1\0";

/// 版本串（静态，不用释放）。
#[unsafe(no_mangle)]
pub extern "C" fn qj_version() -> *const c_char {
    VERSION.as_ptr() as *const c_char
}

/// 建引擎。`dict_path` 必须给；`lm_path` 为空或打不开时退回只用词库词频整句
/// （B 档兜底）。失败返回空指针。
#[unsafe(no_mangle)]
pub extern "C" fn qj_create(dict_path: *const c_char, lm_path: *const c_char) -> *mut State {
    let dict_path = match cstr_to_string(dict_path) {
        Some(p) => p,
        None => return ptr::null_mut(),
    };
    let dictionary = match Dictionary::from_path(Path::new(&dict_path)) {
        Ok(d) => d,
        Err(_) => return ptr::null_mut(),
    };
    let mut engine = Engine::new(dictionary);
    if let Some(lm_path) = cstr_to_string(lm_path) {
        if let Ok(model) = BigramModel::from_path(Path::new(&lm_path)) {
            engine = engine.with_language_model(Box::new(model));
        }
    }
    let mut state = State {
        engine,
        candidates: Vec::new(),
        preedit: String::new(),
        last_commit: String::new(),
    };
    state.refresh();
    Box::into_raw(Box::new(state))
}

#[unsafe(no_mangle)]
pub extern "C" fn qj_destroy(state: *mut State) {
    if !state.is_null() {
        unsafe {
            drop(Box::from_raw(state));
        }
    }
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

/// 选第 `index` 个候选，上屏。返回 1 表示有上屏文字（读 `qj_last_commit`）。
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
