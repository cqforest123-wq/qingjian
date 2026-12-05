//! iOS 的字体文件清单。路径以 iOS 27.2 模拟器实测为准（真机同为运行时根目录布局）。
//!
//! - 界面字体 SF Pro：`/System/Library/Fonts/SFNS.ttf`（模拟器实测在列）；
//!   找不到时回退 Helvetica。
//! - 中文：PingFang.ttc 在系统资产目录里，目录名带哈希，扫一层找出来
//!   （与 macOS 的 `pingfang_paths` 同一路）；找不到退回 FontServices 里的
//!   UI 版 PingFangUI.ttc，再退回 Hiragino Sans GB。
//! - Emoji：`/System/Library/Fonts/Apple Color Emoji.ttc`（模拟器实测在列）。
//! - 注意：`drawable()` 会先探每张面有没有 glyf / CFF / CFF2 轮廓表，
//!   画不出的文件在 `FontLibrary::build` 里自动跳过并落到下一个回退，
//!   所以这里只给候选清单，不在这里判轮廓.

use std::path::PathBuf;

const SYSTEM_FONTS: &str = "/System/Library/Fonts";

/// 界面字体：SF Pro（文件名 SFNS，字族名 `.SF NS`）。
pub(super) fn ui_fonts() -> Vec<PathBuf> {
    vec![
        PathBuf::from(format!("{SYSTEM_FONTS}/SFNS.ttf")),
        PathBuf::from(format!("{SYSTEM_FONTS}/Helvetica.ttc")),
    ]
}

/// 界面字体的其余字重：SF 是可变字体、苹方是多字重集合，不用另加文件。
pub(super) fn ui_weight_fonts() -> Vec<PathBuf> {
    Vec::new()
}

/// 按 locale 要的汉字字体，加日文作为日语译文的回退。
pub(super) fn script_fonts(locale: &str) -> Vec<PathBuf> {
    let mut fonts = Vec::new();
    if !locale.starts_with("ja") {
        fonts.extend(pingfang_paths());
        // PingFang 找不到或画不出（见 `drawable`）时的简体兜底，依次往后
        for fallback in ["Hiragino Sans GB.ttc", "Supplemental/Songti.ttc"] {
            fonts.push(PathBuf::from(format!("{SYSTEM_FONTS}/{fallback}")));
        }
    }
    fonts.push(PathBuf::from(format!(
        "{SYSTEM_FONTS}/ヒラギノ角ゴシック W4.ttc"
    )));
    fonts
}

pub(super) fn emoji_fonts() -> Vec<PathBuf> {
    vec![PathBuf::from(format!(
        "{SYSTEM_FONTS}/Apple Color Emoji.ttc"
    ))]
}

/// PingFang.ttc 在系统资产目录里，目录名带哈希，要扫一层找出来；找不到退回 FontServices 里的 UI 版。
fn pingfang_paths() -> Vec<PathBuf> {
    let mut found = Vec::new();
    if let Ok(assets) = std::fs::read_dir("/System/Library/AssetsV2") {
        for bucket in assets.flatten() {
            if !bucket
                .file_name()
                .to_string_lossy()
                .starts_with("com_apple_MobileAsset_Font")
            {
                continue;
            }
            let Ok(entries) = std::fs::read_dir(bucket.path()) else {
                continue;
            };
            for asset in entries.flatten() {
                let candidate = asset.path().join("AssetData/PingFang.ttc");
                if candidate.is_file() {
                    found.push(candidate);
                }
            }
        }
    }
    found.push(PathBuf::from(
        "/System/Library/PrivateFrameworks/FontServices.framework/Versions/A/Resources/Reserved/PingFangUI.ttc",
    ));
    found
}
