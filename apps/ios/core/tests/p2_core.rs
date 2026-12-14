//! P2 拼音核心 host 测试（宿主 macOS 上跑）：真数据 dict.qj + lm-top8.qj。
//! 全拼 / 简拼 / 整句 / 纠错 / 学习 / 退格 / 光标，各有可复核的断言。
//! iOS 模拟器上的同一链路（键盘打字）由 Xcode UI 测试再验一遍。

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::PathBuf;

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

fn open() -> *mut State {
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    let st = qj_create(dict.as_ptr(), lm.as_ptr());
    assert!(!st.is_null(), "qj_create 失败：检查数据路径");
    st
}

fn open_learn(dir: &str) -> *mut State {
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    let d = CString::new(dir).unwrap();
    let st = qj_create_with_learn_dir(dict.as_ptr(), lm.as_ptr(), d.as_ptr());
    assert!(!st.is_null(), "qj_create_with_learn_dir 失败");
    st
}

fn push_str(st: *mut State, s: &str) {
    for ch in s.chars() {
        assert_eq!(qj_push(st, ch as u32), 1);
    }
}

fn preedit(st: *mut State) -> String {
    read_string(|b, n| qj_preedit(st, b, n))
}

fn cands(st: *mut State) -> Vec<String> {
    let n = qj_candidate_count(st);
    (0..n)
        .map(|i| read_string(|b, m| qj_candidate(st, i, b, m)))
        .collect()
}

fn commit_text(st: *mut State) -> String {
    read_string(|b, n| qj_last_commit(st, b, n))
}

/// 全拼 + 整句：多音节输入，bigram + Viterbi 出整句首选。
#[test]
fn full_pinyin_sentence() {
    let st = open();
    push_str(st, "zhongguo");
    assert_eq!(cands(st)[0], "中国");
    qj_reset(st);
    push_str(st, "woxiangqubeijing");
    assert_eq!(cands(st)[0], "我想去北京");
    assert_eq!(preedit(st), "wo'xiang'qu'bei'jing");
    qj_destroy(st);
}

/// 简拼：首字母缩写与混拼。
#[test]
fn jianpin() {
    let st = open();
    push_str(st, "wm");
    assert_eq!(cands(st)[0], "我们");
    qj_reset(st);
    push_str(st, "zg");
    assert!(cands(st).contains(&"中国".to_string()), "zg 应有 中国");
    qj_reset(st);
    push_str(st, "zhgr");
    assert_eq!(cands(st)[0], "这个人");
    qj_reset(st);
    push_str(st, "kaif");
    assert_eq!(cands(st)[0], "开发");
    qj_destroy(st);
}

/// 基础纠错：换位敲错纠回（拼写纠错默认开）。
#[test]
fn correction_transposition() {
    let st = open();
    push_str(st, "nihoa");
    assert_eq!(cands(st)[0], "你好");
    assert_eq!(preedit(st), "ni'hao");
    qj_destroy(st);
}

/// 前缀选词 hold 住、剩余拼音继续组句；空格整句一次上屏。
#[test]
fn hold_then_space_commits_sentence() {
    let st = open();
    push_str(st, "woxiangqubeijing");
    assert_eq!(qj_select(st, 3), 1);
    assert_eq!(commit_text(st), "", "前缀选词先 hold，不立即上屏");
    assert_eq!(preedit(st), "我想去bei'jing");
    assert_eq!(cands(st)[0], "北京");
    assert_eq!(qj_space(st), 1);
    assert_eq!(commit_text(st), "我想去北京");
    assert_eq!(qj_is_composing(st), 0);
    qj_destroy(st);
}

/// 学习：选一次非首选，下次同输入它提前；落盘后新引擎重读仍保留。
#[test]
fn learning_promotes_and_persists() {
    let dir: PathBuf = std::env::temp_dir().join("qingjian_p2_learn_test");
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let dir_str = dir.to_string_lossy().into_owned();

    let st = open_learn(&dir_str);
    push_str(st, "nihao");
    let before = cands(st);
    let pos_before = before.iter().position(|c| c == "你好久").unwrap();
    assert_eq!(pos_before, 3, "选之前 你好久 应在第 4 位，实际 {before:?}");
    qj_select(st, pos_before);
    qj_flush(st);
    assert!(
        dir.join("user.tsv").exists(),
        "flush 后应落盘 user.tsv"
    );
    let saved = std::fs::read_to_string(dir.join("user.tsv")).unwrap();
    assert!(saved.contains("你好久"), "user.tsv 应记下 你好久");

    push_str(st, "nihao");
    let after = cands(st);
    let pos_after = after.iter().position(|c| c == "你好久").unwrap();
    assert!(
        pos_after < pos_before,
        "选过一次后 你好久 应提前：{pos_before} -> {pos_after}，{after:?}"
    );
    assert!(pos_after <= 1, "你好久 应进前二，实际第 {} 位", pos_after + 1);
    qj_destroy(st);

    // 新引擎同目录重读，学习保留。
    let st2 = open_learn(&dir_str);
    push_str(st2, "nihao");
    let reopened = cands(st2);
    let pos_reopen = reopened.iter().position(|c| c == "你好久").unwrap();
    assert!(
        pos_reopen <= 1,
        "重启后 你好久 应仍在前二，实际第 {} 位",
        pos_reopen + 1
    );
    qj_destroy(st2);
    let _ = std::fs::remove_dir_all(&dir);
}

/// 清零与学习开关（0.3.18）：清零后排序回到默认、落盘空表、重启不回来；
/// 关学习后选词不再记，已学的仍参与排序。
#[test]
fn clear_learning_and_learning_toggle() {
    let dir: PathBuf = std::env::temp_dir().join("qingjian_p2_clear_test");
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let dir_str = dir.to_string_lossy().into_owned();

    let st = open_learn(&dir_str);
    push_str(st, "nihao");
    let pos = cands(st).iter().position(|c| c == "你好久").unwrap();
    qj_select(st, pos);
    qj_flush(st);
    assert!(std::fs::read_to_string(dir.join("user.tsv"))
        .unwrap()
        .contains("你好久"));

    qj_clear_learning(st);
    let saved = std::fs::read_to_string(dir.join("user.tsv")).unwrap();
    assert!(!saved.contains("你好久"), "清零后 user.tsv 不应再有旧词：{saved}");
    push_str(st, "nihao");
    let pos_after_clear = cands(st).iter().position(|c| c == "你好久").unwrap();
    assert_eq!(pos_after_clear, 3, "清零后 你好久 应回默认第 4 位");

    // 关学习：选了也不记，落盘仍是空的
    qj_set_learning(st, 0);
    qj_select(st, pos_after_clear);
    qj_flush(st);
    let saved = std::fs::read_to_string(dir.join("user.tsv")).unwrap();
    assert!(!saved.contains("你好久"), "关学习后不应记新选择：{saved}");
    // 重新开学习：选了照记
    qj_set_learning(st, 1);
    push_str(st, "nihao");
    let pos = cands(st).iter().position(|c| c == "你好久").unwrap();
    qj_select(st, pos);
    qj_flush(st);
    assert!(std::fs::read_to_string(dir.join("user.tsv"))
        .unwrap()
        .contains("你好久"));
    qj_destroy(st);

    // 重启同目录：清零前的数据不回来（只有重开学习后选的那一次）
    let st2 = open_learn(&dir_str);
    push_str(st2, "nihao");
    let pos_reopen = cands(st2).iter().position(|c| c == "你好久").unwrap();
    assert!(pos_reopen <= 1, "重开学习后选过的应仍提前，实际第 {} 位", pos_reopen + 1);
    qj_destroy(st2);
    let _ = std::fs::remove_dir_all(&dir);
}

/// 学习目录坏了也不崩：不存在、是个文件，都退回只在内存里学。
#[test]
fn learn_dir_fallback_never_crashes() {
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    for bad in [
        "/tmp/qingjian_p2_no_such_dir_xyz/deep",
        "/Volumes/1T/qingjian/data/generated/dict.qj",
    ] {
        let d = CString::new(bad).unwrap();
        let st = qj_create_with_learn_dir(dict.as_ptr(), lm.as_ptr(), d.as_ptr());
        assert!(!st.is_null(), "坏学习目录也应建出引擎：{bad}");
        push_str(st, "nihao");
        assert_eq!(cands(st)[0], "你好");
        qj_flush(st);
        qj_destroy(st);
    }
}

/// 退格 + 光标：光标左移后退格删光标前一格；音节删除；光标位置与拼音行对应。
/// 注意：光标在组句中间时，剩余拼音单独成段（`ni'h'o`），这是引擎
/// `marked_segments` 的表示法，光标位置以 `qj_cursor` 返回的字符下标为准。
#[test]
fn cursor_and_backspace() {
    let st = open();
    push_str(st, "nihao");
    assert_eq!(preedit(st), "ni'hao");
    // 光标在末尾（拼音行 6 个字符）。
    assert_eq!(qj_cursor(st), 6);
    // 左移一格：组句光标到 "niha" 后，拼音行光标到 "ni'ha" 后（第 5 位），
    // 剩余的 o 单独成段。
    assert_eq!(qj_cursor_left(st), 1);
    assert_eq!(qj_cursor(st), 5);
    assert_eq!(preedit(st), "ni'ha'o");
    // 退格删光标前的 a：组句变 "niho"，拼音行 "ni'h'o"，光标第 4 位。
    assert_eq!(qj_backspace(st), 1);
    assert_eq!(preedit(st), "ni'h'o");
    assert_eq!(qj_cursor(st), 4);
    // 再左移两格到 "n" 后，删音节：组句变 "iho"，光标到头。
    assert_eq!(qj_cursor_left(st), 1);
    assert_eq!(qj_cursor(st), 2);
    assert_eq!(preedit(st), "ni'ho");
    assert_eq!(qj_cursor_left(st), 1);
    assert_eq!(qj_cursor(st), 1);
    assert_eq!(preedit(st), "n'iho");
    assert_eq!(qj_delete_syllable(st), 1);
    assert_eq!(preedit(st), "iho");
    assert_eq!(qj_cursor(st), 0);
    // 光标到头再左移不动；到尾再右移不动。
    assert_eq!(qj_cursor_left(st), 0);
    assert_eq!(qj_cursor(st), 0);
    assert_eq!(qj_cursor_right(st), 1);
    assert_eq!(qj_cursor(st), 1);
    assert_eq!(qj_cursor_right(st), 1);
    assert_eq!(qj_cursor(st), 2);
    assert_eq!(qj_cursor_right(st), 1);
    assert_eq!(qj_cursor(st), 3);
    assert_eq!(qj_cursor_right(st), 0);
    assert_eq!(qj_cursor(st), 3);
    qj_destroy(st);
}
