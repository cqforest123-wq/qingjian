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
void qj_set_gloss_enabled(void *state, uint8_t enabled);
size_t qj_candidate_gloss(void *state, size_t index, char *buf, size_t buf_len);
uint8_t qj_select_gloss(void *state, size_t index);
char *qj_font_self_test(void);
void qj_free_string(char *p);

#endif
