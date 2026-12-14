// QingjianFFI.h — Rust 静态库 libqingjian_ios.a 的 C ABI（见 apps/ios/core/src/lib.rs）
// App 与键盘扩展共用此头文件（SWIFT_OBJC_BRIDGING_HEADER）。
#ifndef QingjianFFI_h
#define QingjianFFI_h

#include <stddef.h>
#include <stdint.h>

const char *qj_version(void);
void *qj_create(const char *dict_path, const char *lm_path);
void *qj_create_with_learn_dir(const char *dict_path, const char *lm_path, const char *learn_dir);
void qj_destroy(void *state);
void qj_flush(void *state);
// 候选排序学习开关：0 关（不再记新选择，已学的仍参与排序），非 0 开。
void qj_set_learning(void *state, uint8_t enabled);
// 清空全部候选排序学习记录（内存各表 + 落盘空表）；个人词库/生词本不动。
void qj_clear_learning(void *state);
uint8_t qj_push(void *state, uint32_t ch);
uint8_t qj_backspace(void *state);
uint8_t qj_delete_syllable(void *state);
uint8_t qj_cursor_left(void *state);
uint8_t qj_cursor_right(void *state);
size_t qj_cursor(void *state);
uint8_t qj_select(void *state, size_t index);
uint8_t qj_space(void *state);
uint8_t qj_commit_raw(void *state);
uint8_t qj_is_composing(void *state);
void qj_reset(void *state);
size_t qj_preedit(void *state, char *buf, size_t buf_len);
size_t qj_candidate_count(void *state);
size_t qj_candidate(void *state, size_t index, char *buf, size_t buf_len);
size_t qj_last_commit(void *state, char *buf, size_t buf_len);
uint8_t qj_load_glossary(void *state, const char *glossary_path);
uint8_t qj_load_glossary_layered(void *state, const char *glossary_path, const char *personal_path);
uint8_t qj_reload_personal_glossary(void *state);
uint8_t qj_load_pronunciations(void *state, const char *ipa_path);
uint8_t qj_load_examples(void *state, const char *examples_path);
size_t qj_daily_glossary_entry(const char *glossary_path, const char *ipa_path, const char *examples_path, size_t index, char *buf, size_t buf_len);
size_t qj_wordbook_example(void *state, const char *chinese, const char *english, char *buf, size_t buf_len);
void qj_set_gloss_enabled(void *state, uint8_t enabled);
// bit0..bit8: z_zh, c_ch, s_sh, n_l, f_h, l_r, an_ang, en_eng, in_ing。
void qj_set_fuzzy(void *state, uint32_t mask);
uint32_t qj_fuzzy_mask(void *state);
// 0 全拼，1 小鹤，2 自然码，3 智能ABC，4 小浪，5 首道，6 拼音加加；未知回落全拼。
void qj_set_shuangpin(void *state, uint32_t code);
uint32_t qj_shuangpin_code(void *state);
// 0 简体，1 繁体台湾，2 繁体香港，3 通用繁体；未知回落简体。
void qj_set_traditional(void *state, uint32_t code);
uint32_t qj_traditional_code(void *state);
size_t qj_candidate_gloss(void *state, size_t index, char *buf, size_t buf_len);
uint8_t qj_select_gloss(void *state, size_t index);
size_t qj_candidate_gloss_detail(void *state, size_t index, char *buf, size_t buf_len);
uint8_t qj_select_gloss_sense(void *state, size_t index, size_t sense);
size_t qj_personal_list(const char *personal_path, char *buf, size_t buf_len);
uint8_t qj_personal_set(const char *personal_path, const char *word, const char *english);
uint8_t qj_personal_remove(const char *personal_path, const char *word);
char *qj_font_self_test(void);
void qj_free_string(char *p);

#endif
