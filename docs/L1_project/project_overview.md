# プロジェクト概要

## 目的

Ubuntu 24.04 LTS / GNOME 環境を再現可能にするためのシェルスクリプト・設定ファイル集。
背景と設計上の制約は [L0_concept/concept.md](../L0_concept/concept.md) を参照。

## 技術スタック

| 項目 | 内容 | 根拠 |
|---|---|---|
| 言語 | bash / POSIX sh | `install-all.sh:1`、`applications/keyd/fep-toggle.sh:1` |
| 言語 | Python 3（標準ライブラリのみ） | `scripts/battery-alert/battery_alert.py:1-6`、`applications/mpv-player/mpv-player.py:1-6` |
| 言語 | GNOME Shell JavaScript | `scripts/fep-switcher/extension.js:1-5`、`scripts/app-switch-us-input/extension.js:1-4` |
| 言語 | Vim script | `scripts/vim-switch-us-input/plugin/vim-switch-us-input.vim` |
| OS パッケージ導入 | apt | `scripts/core-tools/install.sh:9-10` |
| ビルドツール・プロジェクト用パッケージマネージャ | なし | ルートにマニフェストが存在しない |
| CI | PR ゲート（登録0件） | `.github/workflows/ci-gate.yml` |
| テスト | 手動実行 | [L2_development/test.md](../L2_development/test.md) |

## 主要機能

| 分類 | 機能 | 場所 |
|---|---|---|
| 一括導入 | 主要モジュールの一括インストール | `install-all.sh` |
| 一括導入 | 汎用 CLI ツールの導入 | `scripts/core-tools/` |
| 設定 | GNOME・Mozc の設定 | `scripts/core-gnome-settings/` |
| 設定 | ThinkPad のバッテリー充電閾値 | `scripts/core-t480s-settings/` |
| 入力 | キーリマップと FEP トグル | `applications/keyd/` |
| 入力 | 入力ソースの切替と自動 US 化 | `scripts/{fep-switcher,app-switch-us-input,tmux-switch-us-input,vim-switch-us-input}/` |
| 入力 | テキスト展開 | `applications/espanso/` |
| 入力 | オフライン音声入力 | `scripts/voice-input/` |
| アプリ | 端末・メディア・ダウンロードの設定 | `applications/{alacritty,mpv-player,yt-dlp}/` |
| アプリ | CDP 有効の Chrome と YouTube ランチャー | `applications/{chrome,youtube}/` |
| アプリ | Dolphin の XWayland 起動 | `applications/dolphin/` |
| デスクトップ | search-light のトグル | `gnome-extensions/` |
| デスクトップ | バッテリー低下通知 | `scripts/battery-alert/` |

動作仕様と設計判断は
[specification_summary.md](../L3_implementation/specification_summary.md) を参照。
