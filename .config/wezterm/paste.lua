-- Ctrl+V: クリップボードの中身の種類を見て、貼れるものを貼る。
--   文字がある         → 文字を貼る (PasteFrom。ほかの形式が一緒にあっても文字を優先する)
--   文字が無く画像だけ → 画像を develop に送ってパスを貼る (Alt+V と同じ。image_paste.lua)
--   どちらも無い       → 何も送らず、通知 (toast) で理由を出す
--
-- 種類は clip-kind.exe (wezterm と同じフォルダ。ソースは clip-kind/) で調べる。約 10 ms で終わる。
-- 文字が無いときに PasteFrom をそのまま使うと空の貼り付けが送られ、Claude Code が画像を探しに行って
-- 「No image found in clipboard」と出す。それを避けるため、先に種類を調べる。
-- clip-kind.exe が無い・動かないときは、これまでどおり PasteFrom で文字を貼る。
local wezterm = require("wezterm")

local M = {}

local exe = wezterm.config_dir .. "/clip-kind.exe"
local title = "貼り付け (Ctrl+V)"

local messages = {
  files = "クリップボードにあるのはファイルです。ファイルは貼り付けられません",
  none = "クリップボードに貼り付けられるもの (文字・画像) がありません",
}

function M.paste(window, pane)
  local ok, success, stdout = pcall(wezterm.run_child_process, { exe })
  local kind = (ok and success) and (stdout or ""):match("^%s*(%a+)") or nil

  if kind == "image" then
    require("image_paste").paste(window, pane)
  elseif messages[kind] then
    window:toast_notification(title, messages[kind], nil, 4000)
  else
    -- text、または clip-kind.exe を使えなかったとき
    window:perform_action(wezterm.action.PasteFrom("Clipboard"), pane)
  end
end

return M
