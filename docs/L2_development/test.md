# テスト

PR のゲートにはテストを登録していない。一括実行用のランナーはないため、リポジトリルートから個別に実行する。

## 実行方法

```bash
bash tests/test_install.sh
bash tests/lint_shell.sh
bash tests/test_dolphin_install.sh
bash tests/test_launcher_install.sh
bash tests/test_espanso_shortcut.sh
python3 -m unittest discover -s scripts/battery-alert/tests
python3 -m unittest discover -s scripts/core-t480s-settings/tests
python3 -m unittest discover -s applications/mpv-player/tests
bash scripts/voice-input/tests/test_voice_input.sh
bash scripts/vim-switch-us-input/tests/test-vim-switch-us-input.sh
```

| テスト | 検証内容 | 前提 |
|---|---|---|
| `tests/test_install.sh` | 一括導入対象の構文、参照ファイル、呼び出し、既存設定の保護、再実行、失敗時の継続と伝播 | なし（shellcheck がなければ `bash -n`） |
| `tests/lint_shell.sh` | リポジトリ内の全 `install.sh` と `install-all.sh` の構文 | 同上 |
| `tests/test_dolphin_install.sh` | desktop entry の生成、再実行、編集済み entry の保護 | システムに Dolphin の desktop entry があること |
| `tests/test_launcher_install.sh` | Chrome・YouTube ランチャーの導入、再実行、desktop entry とアイコンの解決、Chrome の起動 | なし（`desktop-file-validate` があれば使用） |
| `tests/test_espanso_shortcut.sh` | espanso トグルのショートカット登録、既存ショートカットとキーの保持、再実行、設定を読めない場合の中断 | なし |
| `scripts/battery-alert/tests/` | しきい値、通知済み状態、通知判定 | なし |
| `scripts/core-t480s-settings/tests/` | 充電閾値の更新、無関係な設定の保持、再実行 | なし |
| `applications/mpv-player/tests/` | 引数、メディア検出、playlist、mpv コマンド、削除フロー | なし |
| `scripts/voice-input/tests/` | 録音から文字起こし、コピーまでと、サーバー停止時の通知 | なし |
| `scripts/vim-switch-us-input/tests/` | `InsertLeave` 時の D-Bus 呼び出し引数 | Vim、`timeout` |

## 方針

- **実環境を変更しない**: `sudo`、パッケージ導入、録音、D-Bus などはスタブに置き換え、
  `HOME` や状態ファイルは一時ディレクトリへ向ける。
- **固定リストと動的検出の併用**: `tests/test_install.sh` は一括導入の対象を固定リストで検証する。
  `tests/lint_shell.sh` は `install.sh` を動的に検出するため、個別導入のモジュールも対象になる。

## 自動テストの対象外

次は実機で動作を確認する。

- `scripts/core-gnome-settings/apply-settings.sh`
- GNOME 拡張（`fep-switcher`、`app-switch-us-input`）と `gnome-extensions/` のトリガー
- `applications/keyd/default.conf` のキー動作
- `applications/chrome/` と `applications/youtube/` の CDP 連携
- whisper.cpp の認識精度と systemd サービスの起動
