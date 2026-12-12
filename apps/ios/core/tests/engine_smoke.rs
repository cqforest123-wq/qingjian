//! FFI 冒烟测试（宿主 macOS 上跑）：真数据 dict.qj + lm-top8.qj，
//! 走 qj_push / qj_candidate / qj_select 全链路。iOS 模拟器上的同一链路
//! 由 Xcode UI 测试再验一遍。

use std::ffi::{CStr, CString};
use std::os::raw::c_char;

use qingjian_ios::*;

fn read_string(get: impl Fn(*mut c_char, usize) -> usize) -> String {
    let need = get(std::ptr::null_mut(), 0);
    let mut buf = vec![0 as c_char; need + 1];
    let got = get(buf.as_mut_ptr(), buf.len());
    assert_eq!(got, need);
    unsafe { CStr::from_ptr(buf.as_ptr()) }
        .to_string_lossy()
        .into_owned()
}

fn open() -> *mut qingjian_ios::State {
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    let st = qj_create(dict.as_ptr(), lm.as_ptr());
    assert!(!st.is_null(), "qj_create 失败：检查数据路径");
    st
}

fn push_str(st: *mut State, s: &str) {
    for ch in s.chars() {
        assert_eq!(qj_push(st, ch as u32), 1);
    }
}

#[test]
fn nihao_candidates_and_commit() {
    let st = open();
    push_str(st, "nihao");
    assert_eq!(qj_is_composing(st), 1);
    let preedit = read_string(|b, n| qj_preedit(st, b, n));
    assert!(!preedit.is_empty(), "拼音行不应为空");
    let n = qj_candidate_count(st);
    assert!(n > 0, "nihao 应有候选，实际 0 个");
    let first = read_string(|b, n| qj_candidate(st, 0, b, n));
    assert!(!first.is_empty());
    assert_eq!(qj_select(st, 0), 1);
    let commit = read_string(|b, n| qj_last_commit(st, b, n));
    assert_eq!(commit, first, "上屏文字应等于选中的候选");
    assert!(!commit.is_empty());
    qj_destroy(st);
}

#[test]
fn backspace_space_enter() {
    let st = open();
    push_str(st, "ni");
    assert_eq!(qj_backspace(st), 1);
    assert_eq!(qj_is_composing(st), 1);
    push_str(st, "hao");
    assert_eq!(qj_space(st), 1);
    let commit = read_string(|b, n| qj_last_commit(st, b, n));
    assert!(!commit.is_empty(), "空格应上屏首选");
    assert_eq!(qj_is_composing(st), 0);
    push_str(st, "nihao");
    assert_eq!(qj_commit_raw(st), 1);
    let raw = read_string(|b, n| qj_last_commit(st, b, n));
    assert_eq!(raw, "nihao", "回车应原样上屏拼音");
    qj_destroy(st);
}

#[test]
fn backspace_when_idle_returns_zero() {
    let st = open();
    assert_eq!(qj_backspace(st), 0);
    assert_eq!(qj_space(st), 0);
    qj_destroy(st);
}

#[test]
fn font_self_test_reports_pingfang() {
    let raw = qj_font_self_test();
    assert!(!raw.is_null());
    let text = unsafe { CStr::from_ptr(raw) }.to_string_lossy().into_owned();
    qj_free_string(raw);
    assert!(
        text.contains("pingfang=1"),
        "宿主 macOS 上也应找到 PingFang：{text}"
    );
}

#[test]
fn gloss_display_and_commit_english() {
    let st = open();
    let gloss = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    assert_eq!(qj_load_glossary(st, gloss.as_ptr()), 1, "译词表应能加载");
    push_str(st, "nihao");
    let first = read_string(|b, n| qj_candidate(st, 0, b, n));
    assert_eq!(first, "你好");
    let g = read_string(|b, n| qj_candidate_gloss(st, 0, b, n));
    assert!(g.contains("hello"), "你好 的译词应含 hello，实际 {g}");
    assert_eq!(qj_select_gloss(st, 0), 1, "点译词应上屏英文");
    let commit = read_string(|b, n| qj_last_commit(st, b, n));
    assert!(commit.contains("hello"), "上屏应为英文 hello，实际 {commit}");
    assert!(!commit.contains("int."), "上屏英文不带词性，实际 {commit}");
    qj_destroy(st);
}

#[test]
fn gloss_toggle_off_hides_gloss() {
    let st = open();
    let gloss = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    assert_eq!(qj_load_glossary(st, gloss.as_ptr()), 1);
    qj_set_gloss_enabled(st, 0);
    push_str(st, "nihao");
    let g = read_string(|b, n| qj_candidate_gloss(st, 0, b, n));
    assert!(g.is_empty(), "关译词后不应有译文，实际 {g}");
    assert_eq!(qj_select_gloss(st, 0), 0, "关译词后点译词不应上屏");
    qj_destroy(st);
}
