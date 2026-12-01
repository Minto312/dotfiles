---
name: gws
description: Google Workspace CLI (gws) で Gmail・Drive・Docs・Sheets・Calendar などを操作する。「メールを送って」「カレンダーに予定追加」「スプレッドシートを読んで」「Drive からダウンロード」などで起動。
disable-model-invocation: false
allowed-tools: Bash, Read, Write
---

# gws — Google Workspace CLI の使い方

gws (`@googleworkspace/cli`) は Google Workspace の18サービス (Gmail, Drive, Docs, Sheets, Calendar, Slides, Tasks, Chat, Meet, Forms 等) を単一 CLI で操作するツール。

## 基本構文

```
gws <service> <resource> [sub-resource] <method> [flags]
```

主要フラグ:

- `--params '<JSON>'` — URL / クエリパラメータ（例: `{"fileId": "abc"}`, `{"userId": "me"}`）
- `--json '<JSON>'` — リクエストボディ（POST / PATCH / PUT 時）
- `--upload <PATH>` — アップロードするローカルファイル
- `-o <PATH>` — バイナリレスポンスの保存先（**カレントディレクトリ配下のみ**、絶対パス不可）
- `--format <FMT>` — 出力形式: `json` (デフォルト) / `table` / `yaml` / `csv`
- `--page-all` — 自動ページング（NDJSON 出力）
- `--dry-run` — 実行せずに検証のみ

## 認証

初回は `gws auth login` をターミナルで実行（ブラウザが開く OAuth フロー）。認証情報は OS のキーリング（develop マシンでは Secret Service）に保存される。

### アカウントの使い分け（Raim / JINGS / シンギュラ / dxr）

| コマンド | アカウント | 設定ディレクトリ |
|---|---|---|
| `gws` | Raim アカウント | `~/.config/gws` |
| `gws-jings` | JINGS アカウント | `~/.config/gws-jings` |
| `gws-singula` | シンギュラ（シンギュラリティバトルクエスト）のインターン用アカウント | `~/.config/gws-singula` |
| `gws-dxr` | dxr（デジタルレシピ）のアカウント | `~/.config/gws-dxr` |

- **JINGS の Drive・メール・カレンダーは `gws-jings`**（`~/workspace/jings/` 配下の作業が該当）。サブコマンド・フラグは `gws` と同じで、`gws` を `gws-jings` に置き換えるだけ
- **シンギュラの Drive・メールは `gws-singula`**（`~/workspace/singula/` 配下の作業が該当）。事務局が共有するファイルは、Raim のアカウントからは 404 になり、シンギュラのアカウントでしか開けないことがある
- **dxr の Drive・メール・カレンダーは `gws-dxr`**（`~/workspace/dxr/` 配下の作業が該当）
- どのアカウントで動いているか迷ったら `gws-jings auth status 2>/dev/null | grep user`（`gws-singula`・`gws-dxr` も同じ）
- gws 0.22 で複数アカウント機能（`--account`）は削除済み。だから設定ディレクトリごと `GOOGLE_WORKSPACE_CLI_CONFIG_DIR` で分けている（`~/dotfiles/scripts/gws-jings/`）
- 🔴 **別ディレクトリ用のラッパーは鍵をファイルに置く（`GOOGLE_WORKSPACE_CLI_KEYRING_BACKEND=file`）**。keyring の項目（service=`gws-cli`, user=`$USER`）は設定ディレクトリに関係なく共通なので、別ディレクトリから keyring に新しい鍵を書くと既存の `credentials.enc` が復号できなくなり、gws はそれを自動で消す
- 🔴 **別組織のアカウントでは `client_secret.json` の `project_id` を空にする**。gws はそれを `x-goog-user-project`（クォータ・課金先）として毎回送るので、そのプロジェクトの権限が無いアカウントは全 API が 403（`Caller does not have required permission to use project …`）になる。空にすればヘッダーが付かず、クォータは OAuth クライアント側のプロジェクトに付く（`~/.config/gws-jings/client_secret.json` は空にしてある）
- アカウントを足すときは `gws-jings` と同じ形のラッパーを作り、`client_secret.json` をコピーして `project_id` を空にする

### develop での再ログイン

develop は SSH 先なので、`gws auth login` が待つ `http://localhost:<port>` の callback を手元のブラウザへ通す必要がある。

1. `BROWSER=true gws-jings auth login --scopes <カンマ区切り>` を裏で起動し、出力から URL と port を拾う（スコープは `gws-jings auth status` の `scopes` に揃える）
2. `lenovo-tunnel up <port>` で callback を通す。**port は振り替わると redirect_uri と食い違って失敗する**ので、`ok` 行が同じ番号か確認
3. URL に `&login_hint=<メール>` を足して、ユーザーに手元のブラウザで開いてもらう。長い URL はそのまま渡す
   - 別の手順: develop に、302 で飛ばすだけの小さなサーバを立てる。そのポートも `lenovo-tunnel up` し、ユーザーに `http://localhost:<そのポート>` を開いてもらう
   - 🔴 `ssh lenovo` から `Start-Process` で URL を開かない。`ssh lenovo` のコマンドは Session 0 で動くので、ブラウザは手元の画面に出ない
4. 終わったら `lenovo-tunnel down <port>`

## サービスと代表操作

### Gmail
```bash
# 送信（ヘルパー）
gws gmail +send --to foo@example.com --subject '件名' --body '本文'

# 未読サマリー
gws gmail +triage

# 検索
gws gmail users messages list --params '{"userId": "me", "q": "from:foo@example.com"}'

# 返信（スレッドIDを自動処理）
gws gmail +reply --message-id <ID> --body '返信本文'
```

### Drive
```bash
# アップロード（メタデータ自動）
gws drive +upload ./file.pdf --parent <FOLDER_ID> --name 'ファイル名'

# ファイル検索
gws drive files list --params '{"q": "name contains \"report\"", "pageSize": 10}'

# ダウンロード（バイナリ）
gws drive files get --params '{"fileId": "<ID>", "alt": "media"}' -o local.pdf

# フォルダへの移動
gws drive files update --params '{"fileId": "<ID>", "addParents": "<FOLDER>", "removeParents": "root"}' --json '{}'

# 削除（ゴミ箱に移動 / 復元可能）— **基本はこちらを使う**
gws drive files update --params '{"fileId": "<ID>"}' --json '{"trashed": true}'

# 完全削除（ゴミ箱を経由せず即時削除 / 復元不可）— ⚠️ 通常は使わない
# files.delete は Drive API の仕様上ゴミ箱を経由しない。誤実行のリスクが高いため、
# ユーザーから明示的に「完全削除」「ゴミ箱経由しない」等の指示があった場合のみ使用する。
gws drive files delete --params '{"fileId": "<ID>"}'

# 共有権限追加
gws drive permissions create --params '{"fileId": "<ID>"}' --json '{"role": "reader", "type": "anyone"}'
```

### Docs
```bash
# 作成
gws docs documents create --json '{"title": "ドキュメント名"}'

# 末尾に追記（プレーンテキスト）
gws docs +write --document <DOC_ID> --text '追記する本文'

# 構造化編集（見出し・段落・箇条書き等）は batchUpdate
# → 詳細は export-gdocs スキルの手順4を参照
```

### Sheets
```bash
# 値の読み取り
gws sheets +read --spreadsheet <ID> --range 'Sheet1!A1:C10'

# 行の追記
gws sheets +append --spreadsheet <ID> --range 'Sheet1!A:C' --values '[["a","b","c"]]'

# スプレッドシート作成
gws sheets spreadsheets create --json '{"properties": {"title": "シート名"}}'
```

### Calendar
```bash
# 直近の予定
gws calendar +agenda

# イベント作成（ヘルパー）
gws calendar +insert --calendar primary --summary '会議' --start '2026-04-20T10:00:00+09:00' --end '2026-04-20T11:00:00+09:00'

# イベント一覧
gws calendar events list --params '{"calendarId": "primary", "timeMin": "2026-04-17T00:00:00Z", "maxResults": 20}'

# 空き時間照会
gws calendar freebusy query --json '{"timeMin": "...", "timeMax": "...", "items": [{"id": "primary"}]}'
```

### Chat
```bash
gws chat +send --space <SPACE_ID> --text 'メッセージ'
gws chat spaces list
```

### Tasks
```bash
gws tasks tasklists list
gws tasks tasks insert --params '{"tasklist": "@default"}' --json '{"title": "新タスク"}'
```

## クロスサービスワークフロー

複数サービスを組み合わせた便利コマンド:

```bash
gws workflow +standup-report     # 今日の会議 + 未完了タスク
gws workflow +meeting-prep       # 次の会議の準備情報
gws workflow +email-to-task      # Gmail → Tasks 変換
gws workflow +weekly-digest      # 週次サマリー
gws workflow +file-announce      # Drive ファイルを Chat に通知
```

## よく使うパターン

### スキーマ確認

API の正確なパラメータを調べたいとき:
```bash
gws schema drive.files.list
gws schema docs.documents.batchUpdate --resolve-refs
```

### JSONレスポンスのパース

gws の出力は先頭に `Using keyring backend: keyring` などの stderr 行が混ざる場合があるため、パース時は `2>/dev/null` を付ける:
```bash
gws drive files list --params '{"pageSize": 5}' 2>/dev/null | python3 -c "import sys, json; d=json.load(sys.stdin); print([f['name'] for f in d['files']])"
```

### `userId: "me"` パターン

Gmail / People など多くのサービスで、認証ユーザー自身を指すには `"userId": "me"` を使う。

### ページング

大量データは `--page-all` で自動ページング（NDJSON）:
```bash
gws gmail users messages list --params '{"userId": "me"}' --page-all --page-limit 5
```

## ハマりどころ

- **`-o` の絶対パス不可**: `-o /tmp/out.json` は弾かれる。カレントディレクトリからの相対パスで指定する
- **stderr の汚染**: `Using keyring backend: keyring` が stderr に出るのでパイプ処理時は `2>/dev/null` を推奨
- **delete 系の奇妙な出力**: `files delete` などが `{"saved_file": "download.html", ...}` と返してくることがある（空レスポンスをダウンロード扱いする挙動）が、実際は成功している
- **`files delete` はゴミ箱を経由しない**: Drive API `files.delete` は即時完全削除で復元不可。ファイルを削除したい場合は原則 `files update` で `{"trashed": true}` を送り、ゴミ箱経由にすること（30 日以内なら復元可能）。「成長記録」のように残しておきたい性格のファイルは、削除ではなく別タイトルで新規作成する運用を検討する
- **pre-v1.0**: 破壊的変更の可能性あり。コマンドが動かなくなったら `gws --version` でバージョンを確認

## 関連スキル

- `export-gdocs` — セッション中のレポートを Google Docs に書き出す（gws を使用）

## リファレンス

- 公式リポジトリ: https://github.com/googleworkspace/cli
- `gws --help` でサービス一覧
- `gws <service> --help` で各サービスのリソース一覧
- `gws <service> <resource> --help` で各メソッド一覧
