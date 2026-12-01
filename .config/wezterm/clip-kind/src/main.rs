//! Windows のクリップボードにある形式を調べ、貼り付けに使う種類を標準出力に 1 語で出す。
//!
//! - `text`  : 文字がある (ほかの形式が一緒にあっても文字を優先する。Excel のセルなどは文字と画像の両方を置く)
//! - `image` : 文字が無く、画像 (PNG・DIB・ビットマップ) がある
//! - `files` : 文字も画像も無く、エクスプローラーでコピーしたファイルがある
//! - `none`  : どれも無い
//!
//! wezterm の Ctrl+V (paste.lua) から呼ぶ。PowerShell で同じことをすると起動だけで約 300 ms かかるので、
//! 文字の貼り付けを遅らせないために小さな exe にした。クリップボードは開かず (OpenClipboard を呼ばない)、
//! 形式の有無だけを見るので、ほかのアプリがクリップボードを開いていても待たない。

const CF_BITMAP: u32 = 2;
const CF_DIB: u32 = 8;
const CF_UNICODETEXT: u32 = 13;
const CF_HDROP: u32 = 15;
const CF_DIBV5: u32 = 17;

#[link(name = "user32")]
extern "system" {
    fn IsClipboardFormatAvailable(format: u32) -> i32;
    fn RegisterClipboardFormatW(name: *const u16) -> u32;
}

fn has(format: u32) -> bool {
    format != 0 && unsafe { IsClipboardFormatAvailable(format) } != 0
}

fn main() {
    let png_name: Vec<u16> = "PNG\0".encode_utf16().collect();
    let cf_png = unsafe { RegisterClipboardFormatW(png_name.as_ptr()) };

    let kind = if has(CF_UNICODETEXT) {
        "text"
    } else if has(cf_png) || has(CF_DIBV5) || has(CF_DIB) || has(CF_BITMAP) {
        "image"
    } else if has(CF_HDROP) {
        "files"
    } else {
        "none"
    };
    println!("{kind}");
}
