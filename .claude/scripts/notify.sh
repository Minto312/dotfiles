#!/usr/bin/env bash
# Claude Code hook handler.
# Usage: notify.sh <event> <  <hook JSON on stdin>
#
# Events: prompt (UserPromptSubmit) | stop (Stop) | notify (Notification)
#
# 役割: OSC 777 (notify) エスケープを /dev/tty に出力 → wezterm が Windows 通知に変換
#   - stop: ターンが終わったことを通知する
#   - notify: Claude Code が人の対応を求めていることを通知する
#   - prompt: 何もしない (settings.json のフックの行を残しているため受け付ける)
#
# (以前は長かったターンの終わりに Stop を止めて、Claude に PushNotification を呼ばせて
#  スマホに push していた。Agency で返事がスマホに届くようになり、push が重なるため撤去した)
# (以前は zellij タブ名も書き換えていたが、hook 発火時の active タブが claude の
#  タブとは限らず、無関係なタブをリネームしてしまうため撤去した)

set -uo pipefail

event="${1:-}"
input=$(cat 2>/dev/null || true)

# OSC 777: rxvt-style notification escape (wezterm が OS 通知に変換)
# /dev/tty に書く必要あり (Claude が hook の stdout/stderr を捕捉する場合があるため)
osc_notify() {
  local title="$1" body="$2"
  # 2>/dev/null を先に置く: /dev/tty が無い環境 (制御 TTY 無しで起動された hook) では
  # リダイレクト自体が失敗し、その診断が hook の stderr に漏れるため
  printf '\e]777;notify;%s;%s\e\\' "$title" "$body" 2>/dev/null >/dev/tty || true
}

# 改行除去 + N 文字に切り詰め
trunc() { printf '%s' "$1" | tr '\n' ' ' | cut -c "1-${2:-30}"; }

# hook JSON から 1 フィールド取る (無ければ空文字)
jqr() { jq -r "${1} // \"\"" <<<"$input" 2>/dev/null || true; }

case "$event" in
  stop)
    # transcript_path から「親ディレクトリ名」を抜いてプロジェクト名に
    tp=$(jqr '.transcript_path')
    project=""
    if [[ -n "$tp" ]]; then
      project=$(basename "$(dirname "$tp")")
    fi
    osc_notify "Claude Code" "${project:-task} 完了"
    exit 0
    ;;

  notify)
    msg=$(jqr '.message')
    osc_notify "Claude Code: 要対応" "$(trunc "$msg" 100)"
    exit 0
    ;;
esac

exit 0
