# 整合性確認

PR では `.github/workflows/ci-gate.yml` が実行される。登録ジョブは0件で、製品テストはローカルで実行する。テストコマンドは [test.md](test.md) を参照。

## 1. インストーラを追加・変更したとき

- 実行可能ビットが付いている（`git ls-files -s '*.sh'` で `100755`）。
- 設定ディレクトリへのリンクは `ln -sfn` で張る。
- 一括導入の対象なら、`install-all.sh` と `tests/test_install.sh` の
  `INSTALL_SCRIPTS`・`EXPECTED_CALLS` の両方に追加する（`tests/test_install.sh:13-23,80-89`）。
- リモートから取得するインストーラや鍵の URL は、提供元の公式手順と照合する。

## 2. FEP 切替を変更したとき

次の値は複数ファイルで一致している必要がある。

| 値 | 使用箇所 |
|---|---|
| `/usr/local/bin/fep-toggle` | `applications/keyd/install.sh`、`scripts/fep-switcher/extension.js`、`scripts/core-gnome-settings/apply-settings.sh` |
| `Scroll_Lock` | `applications/keyd/default.conf`、`scripts/core-gnome-settings/apply-settings.sh` |
| D-Bus 名 `org.gnome.Shell.Extensions.FepSwitcher` | `scripts/fep-switcher/extension.js` と、その全クライアント |

keyd の設定は `keyd check applications/keyd/default.conf` で検証できる。

## 3. 実機への反映

```bash
readlink -f ~/.config/{alacritty,mpv,yt-dlp,espanso} /etc/keyd /usr/local/bin/fep-toggle
gsettings get org.gnome.desktop.wm.keybindings switch-windows
gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings
```

リンク先がこのリポジトリを指していること、設定値が
`scripts/core-gnome-settings/apply-settings.sh` と一致することを確認する。

## 4. ドキュメント

- `docs/.ai/repo.profile.json` の `commands` が実在するファイルを指している。
- docs 内のパスと行番号が現在の実装と一致している。
