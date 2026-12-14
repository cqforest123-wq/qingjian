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
fn fuzzy_s_sh_changes_candidates_and_mask_round_trips() {
    let st = open();
    assert_eq!(qj_fuzzy_mask(st), 0, "模糊音缺省应全关");
    push_str(st, "si");
    let candidates = || {
        (0..qj_candidate_count(st))
            .map(|index| read_string(|buf, len| qj_candidate(st, index, buf, len)))
            .collect::<Vec<_>>()
    };
    let exact = candidates();
    assert!(!exact.iter().any(|word| word == "是"), "si 精确候选不应有是：{exact:?}");

    qj_set_fuzzy(st, (1 << 2) | (1 << 20));
    assert_eq!(qj_fuzzy_mask(st), 1 << 2, "未知高位应忽略");
    let fuzzy = candidates();
    assert!(fuzzy.iter().any(|word| word == "是"), "开启 s_sh 后 si 应出现是：{fuzzy:?}");

    qj_set_fuzzy(st, 0);
    assert_eq!(qj_fuzzy_mask(st), 0);
    let disabled = candidates();
    assert!(!disabled.iter().any(|word| word == "是"), "关闭后是应消失：{disabled:?}");
    qj_destroy(st);
}

#[test]
fn shuangpin_schemes_decode_and_unknown_falls_back_to_full_pinyin() {
    let st = open();
    assert_eq!(qj_shuangpin_code(st), 0, "缺省应为全拼");

    // 小鹤：kd = kai，fa = fa
    qj_set_shuangpin(st, 1);
    assert_eq!(qj_shuangpin_code(st), 1);
    push_str(st, "kdfa");
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "开发");
    assert_eq!(read_string(|b, n| qj_preedit(st, b, n)), "kai'fa");

    // 自然码：kl = kai，fa = fa；同一词换一套键位仍出「开发」
    qj_reset(st);
    qj_set_shuangpin(st, 2);
    assert_eq!(qj_shuangpin_code(st), 2);
    push_str(st, "klfa");
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "开发");
    assert_eq!(read_string(|b, n| qj_preedit(st, b, n)), "kai'fa");

    // 未知编号回落全拼，全拼照常打字
    qj_reset(st);
    qj_set_shuangpin(st, 99);
    assert_eq!(qj_shuangpin_code(st), 0, "未知编号应回落全拼");
    push_str(st, "nihao");
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "你好");
    qj_destroy(st);
}

#[test]
fn traditional_variants_convert_candidates_and_commit() {
    let st = open();
    assert_eq!(qj_traditional_code(st), 0, "缺省应为简体");
    let candidates = || {
        (0..qj_candidate_count(st))
            .map(|index| read_string(|buf, len| qj_candidate(st, index, buf, len)))
            .collect::<Vec<_>>()
    };

    // 简体：kaifa 首选「开发」
    push_str(st, "kaifa");
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "开发");

    // 台湾：同一输入即时重查，候选换繁体；选它上屏也是繁体
    qj_set_traditional(st, 1);
    assert_eq!(qj_traditional_code(st), 1);
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "開發");
    assert_eq!(qj_select(st, 0), 1);
    assert_eq!(read_string(|b, n| qj_last_commit(st, b, n)), "開發");

    // 台湾与香港字形取舍不同：这里 → 這裡（台）/ 這裏（港）
    push_str(st, "zheli");
    let taiwan = candidates();
    assert!(taiwan.iter().any(|word| word == "這裡"), "台湾应出這裡：{taiwan:?}");
    qj_set_traditional(st, 2);
    assert_eq!(qj_traditional_code(st), 2);
    let hongkong = candidates();
    assert!(hongkong.iter().any(|word| word == "這裏"), "香港应出這裏：{hongkong:?}");

    // 通用繁体同样转换；未知编号回落简体，候选变回简体
    qj_set_traditional(st, 3);
    assert_eq!(qj_traditional_code(st), 3);
    assert!(candidates().iter().any(|word| word == "這裡" || word == "這裏"));
    qj_set_traditional(st, 99);
    assert_eq!(qj_traditional_code(st), 0, "未知编号应回落简体");
    assert!(candidates().iter().any(|word| word == "这里"));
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
fn wordbook_example_matches_chinese_and_english_exactly() {
    let st = open();
    let examples = CString::new("/Volumes/1T/qingjian/apps/ios/data/examples-en.qj").unwrap();
    assert_eq!(qj_load_examples(st, examples.as_ptr()), 1);
    let lookup = |zh: &str, en: &str| {
        let zh = CString::new(zh).unwrap();
        let en = CString::new(en).unwrap();
        read_string(|buf, len| qj_wordbook_example(st, zh.as_ptr(), en.as_ptr(), buf, len))
    };
    assert_eq!(lookup("你好", "hello"), "Hello!\t你好。");
    assert_eq!(lookup("谢谢", "hello"), "", "中文词必须同时匹配");
    assert_eq!(lookup("你好", "goodbye"), "", "英文释义必须同时匹配");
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

#[test]
fn gloss_detail_second_sense_ipa_and_select() {
    let st = open();
    let gloss = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    assert_eq!(qj_load_glossary(st, gloss.as_ptr()), 1);
    let ipa = CString::new("/Volumes/1T/qingjian/data/generated/english-ipa.qj").unwrap();
    assert_eq!(qj_load_pronunciations(st, ipa.as_ptr()), 1, "音标表应能加载");
    let examples = CString::new("/Volumes/1T/qingjian/data/generated/examples-en.qj").unwrap();
    assert_eq!(qj_load_examples(st, examples.as_ptr()), 1, "例句表应能加载");
    push_str(st, "nihao");
    assert_eq!(read_string(|b, n| qj_candidate(st, 0, b, n)), "你好");
    let detail = read_string(|b, n| qj_candidate_gloss_detail(st, 0, b, n));
    let lines: Vec<&str> = detail.lines().collect();
    assert_eq!(lines.len(), 3, "应有标题行+两条释义，实际 {detail}");
    assert_eq!(lines[0], "你好\t0");
    assert!(lines[1].contains("hello"), "第一条应是 hello，实际 {}", lines[1]);
    assert!(lines[1].contains("/həˈloʊ/"), "第一条应带音标，实际 {}", lines[1]);
    assert!(lines[2].contains("hi"), "第二条应是 hi，实际 {}", lines[2]);
    // 每条释义带生词标记字段；无学习目录不装追踪器，恒为 0
    let f1: Vec<&str> = lines[1].split('\t').collect();
    assert_eq!(f1.len(), 6, "释义行应有六字段（含例句两列），实际 {}", lines[1]);
    assert_eq!(f1[4], "Hello!", "hello 应带 Tatoeba 例句，实际 {}", lines[1]);
    assert_eq!(f1[5], "你好。", "例句应带中文译文，实际 {}", lines[1]);
    assert_eq!(f1[3], "0", "无学习目录生词标记应为 0，实际 {}", lines[1]);
    // 选第二条释义上屏 hi
    assert_eq!(qj_select_gloss_sense(st, 0, 1), 1);
    let commit = read_string(|b, n| qj_last_commit(st, b, n));
    assert!(commit.contains("hi"), "选第二释义应上屏 hi，实际 {commit}");
    assert!(!commit.contains("hello"), "不应上屏 hello，实际 {commit}");
    qj_destroy(st);
}

#[test]
fn gloss_detail_fresh_with_learn_dir() {
    let dir = std::env::temp_dir().join(format!("qingjian-ios-vocab-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    let learn = CString::new(dir.to_str().unwrap()).unwrap();
    let st = qj_create_with_learn_dir(dict.as_ptr(), lm.as_ptr(), learn.as_ptr());
    assert!(!st.is_null(), "qj_create_with_learn_dir 失败");
    let gloss = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    assert_eq!(qj_load_glossary(st, gloss.as_ptr()), 1);
    push_str(st, "nihao");
    let detail = read_string(|b, n| qj_candidate_gloss_detail(st, 0, b, n));
    let lines: Vec<&str> = detail.lines().collect();
    let f1: Vec<&str> = lines[1].split('\t').collect();
    assert_eq!(f1.len(), 6, "释义行应有六字段（含例句两列），实际 {}", lines[1]);
    assert!(f1[4].is_empty() && f1[5].is_empty(), "没装例句表应为空，实际 {}", lines[1]);
    assert_eq!(f1[3], "1", "带学习目录时没见过的 hello 应标生词，实际 {}", lines[1]);
    qj_destroy(st);
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn personal_glossary_priority_crud_and_reload() {
    let dir = std::env::temp_dir().join(format!("qingjian-ios-personal-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let personal_path = dir.join("user-glossary-en.tsv");
    let personal = CString::new(personal_path.to_str().unwrap()).unwrap();

    // 主 App 侧增词：你好 -> hey（覆盖随包 hello），空值拒绝
    let word = CString::new("你好").unwrap();
    let english = CString::new("hey").unwrap();
    assert_eq!(qj_personal_set(personal.as_ptr(), word.as_ptr(), english.as_ptr()), 1);
    let empty = CString::new("").unwrap();
    assert_eq!(qj_personal_set(personal.as_ptr(), word.as_ptr(), empty.as_ptr()), 0);
    let list = read_string(|b, n| qj_personal_list(personal.as_ptr(), b, n));
    assert_eq!(list, "你好\they");

    // 键盘侧分层装载：个人词条优先
    let st = open();
    let gloss = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    assert_eq!(
        qj_load_glossary_layered(st, gloss.as_ptr(), personal.as_ptr()),
        1
    );
    push_str(st, "nihao");
    let g = read_string(|b, n| qj_candidate_gloss(st, 0, b, n));
    assert_eq!(g, "hey", "个人词条应优先于随包 hello，实际 {g}");
    let detail = read_string(|b, n| qj_candidate_gloss_detail(st, 0, b, n));
    assert!(detail.starts_with("你好\t1"), "详情应标个人词库，实际 {detail}");

    // 主 App 改词后键盘重读生效
    let english2 = CString::new("hiya").unwrap();
    assert_eq!(qj_personal_set(personal.as_ptr(), word.as_ptr(), english2.as_ptr()), 1);
    assert_eq!(qj_reload_personal_glossary(st), 1);
    let g = read_string(|b, n| qj_candidate_gloss(st, 0, b, n));
    assert_eq!(g, "hiya", "重读后应显示新个人译词，实际 {g}");

    // 删除后重读回到随包译词
    assert_eq!(qj_personal_remove(personal.as_ptr(), word.as_ptr()), 1);
    assert_eq!(qj_personal_remove(personal.as_ptr(), word.as_ptr()), 0);
    assert_eq!(qj_reload_personal_glossary(st), 1);
    let g = read_string(|b, n| qj_candidate_gloss(st, 0, b, n));
    assert!(g.contains("hello"), "删个人词条后应回到 hello，实际 {g}");

    qj_destroy(st);
    std::fs::remove_dir_all(&dir).unwrap();
}

#[test]
fn daily_glossary_entry_is_deterministic_and_indexed() {
    let glossary = CString::new("/Volumes/1T/qingjian/apps/ios/data/glossary-en.qj").unwrap();
    let ipa = CString::new("/Volumes/1T/qingjian/apps/ios/data/english-ipa.qj").unwrap();
    let examples = CString::new("/Volumes/1T/qingjian/apps/ios/data/examples-en.qj").unwrap();
    let get = |index| read_string(|b, n| {
        qj_daily_glossary_entry(glossary.as_ptr(), ipa.as_ptr(), examples.as_ptr(), index, b, n)
    });
    let first = get(1234);
    assert_eq!(first, get(1234), "相同索引必须返回相同词条");
    assert_ne!(first, get(1235), "相邻日期索引应轮换到下一词条");
    assert_eq!(first.split('\t').count(), 6, "词条应包含释义与可选音标、例句字段");
}
