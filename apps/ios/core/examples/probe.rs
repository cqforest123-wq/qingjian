use std::ffi::{CStr, CString};
use std::os::raw::c_char;

use qingjian_ios::*;

fn read_string(get: impl Fn(*mut c_char, usize) -> usize) -> String {
    let need = get(std::ptr::null_mut(), 0);
    let mut buf = vec![0 as c_char; need + 1];
    get(buf.as_mut_ptr(), buf.len());
    unsafe { CStr::from_ptr(buf.as_ptr()) }
        .to_string_lossy()
        .into_owned()
}

fn main() {
    let dict = CString::new("/Volumes/1T/qingjian/data/generated/dict.qj").unwrap();
    let lm = CString::new("/Volumes/1T/lm-top8.qj").unwrap();
    let st = qj_create(dict.as_ptr(), lm.as_ptr());
    assert!(!st.is_null());
    for ch in "nihao".chars() {
        qj_push(st, ch as u32);
    }
    println!("preedit={}", read_string(|b, n| qj_preedit(st, b, n)));
    let n = qj_candidate_count(st);
    println!("candidates={n}");
    for i in 0..n {
        println!("  [{i}] {}", read_string(|b, n| qj_candidate(st, i, b, n)));
    }
    qj_select(st, 0);
    println!("commit={}", read_string(|b, n| qj_last_commit(st, b, n)));
    let raw = qj_font_self_test();
    println!("fonts={}", unsafe { CStr::from_ptr(raw) }.to_string_lossy());
    qj_free_string(raw);
    qj_destroy(st);
}
