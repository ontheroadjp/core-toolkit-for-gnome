# AI エージェントのミス記録

## 目的

AI エージェント（親・サブエージェント・レビュアー）が作業中に犯したミスを記録する。ある程度溜まった時点で内容を分析し、ミスが起きないように skill / command / hook を改善するための一次データとして使う。

## 運用ルール

- 配置先はリポジトリルート直下の `logs/log_ai_mistakes.md` とする（`docs/` 配下には置かない）。
- 末尾に追記するだけにする。既存エントリは編集も削除もしない。例外として、改善後に `status` だけは更新してよい。
- ファイルを増やさない。このファイル 1 つに追記し続ける。
- 観測した事実だけを書く。憶測は書かない。原因が分からない場合は `root_cause: 不明` とする。
- 個人情報、秘密情報、ユーザー固有の絶対パス・ホームディレクトリ名は書かない。
- 書き込むのは AI だけで、人間は読むだけにする。AI は `/work` の実行中に、承認済みプランの最終項目に従って自動で追記する。追記の契約の正本は `commands/work.md` の「ミス・停止ログへの自動追記（共有契約）」。
- 雛形の「（まだありません…）」行は、最初の追記時に限り削除してよい。

## 記録対象

- 記録する: AI のミス。ユーザーやレビュアー、CI、hook の指摘で発覚したものを含む。
- 記録しない: 設計どおりの承認待ち、正常な完了、ユーザーの方針変更。
- ワークフローが完了せず停止した事例は `logs/log_workflow_stops.md` に記録する。

## エントリ形式

1 エントリは 1 つの `###` 見出しとし、下のキーを固定の順序で書く。見出しは `YYYY-MM-DD-NN <一行要約>`（NN は同日内の連番）。

```text
### YYYY-MM-DD-NN <一行要約>
date:
agent:            # 親 / サブエージェント名 / レビュアー
workflow:         # work / task / task-manager / docs-sync / git-pr / review-merge など
step:             # command 仕様上の位置。例: task Phase 1 Step 2
issue_pr:         # 例: #123 / PR #124 / none
category:         # 下記の語彙から 1 つ
detected_by:      # self | user | reviewer | ci | hook
what_happened:    # 事実のみ
root_cause:       # 仕様の曖昧さ | 仕様の欠落 | 仕様に従わなかった | 文脈不足 | ツール制約 | 不明
impact:           # 手戻り規模。例: 再作業、誤 commit、報告漏れ
preventable_by:   # skill_change | hook | doc | none | unknown
improvement:      # 具体的な改善案。対象ファイルと変更内容
status:           # open | addressed(#issue) | wontfix
```

### category の語彙

- `plan_deviation`: 承認済みプランからの逸脱
- `scope_creep`: 範囲を超えた変更
- `wrong_branch_or_git_state`: 誤ったブランチや git 状態での操作
- `ownership_violation`: 委譲境界の越境（親が行うべきことを他が行った、またはその逆）
- `misreport`: 誤報告・報告漏れ
- `wrong_assumption`: 確認せずに置いた誤った前提
- `language_policy`: 言語指示（日本語対応など）の違反
- `tool_misuse`: ツールの誤用
- `other`: 上記以外

## エントリ

### 2026-12-24-01 docs の commit がないまま push し、PR を作成した
date: 2026-12-24
agent: 親
workflow: docs-sync / git-pr
step: docs-sync Phase 3 Step 3、git-pr の push
issue_pr: #86 / PR #89
category: wrong_branch_or_git_state
detected_by: self
what_happened: 複数のパスを1つの変数に入れて `git add` に渡したところ、パスが1つの引数として扱われて失敗した。後続の push と PR 作成は実行され、PR 本文には未 commit の docs が変更済みとして記載された。レビュー前に commit と push を追加し、PR 本文を直した。
root_cause: 文脈不足（zsh は変数を単語分割しない。`git add` の失敗で後続を止めていなかった）
impact: commit・push・PR 本文の修正をやり直した。merge への影響はない。
preventable_by: hook
improvement: `check-delivery-snapshot.sh` または git-pr の push 直前に、作業ツリーに未 commit の変更がないことを確認し、あれば停止する。
status: open

### 2026-12-24-02 一覧から外れた登録の検索が、承認済みプランより狭かった
date: 2026-12-24
agent: 親
workflow: task / review-merge
step: task Phase 1 Step 3
issue_pr: #88 / PR #91
category: plan_deviation
detected_by: reviewer
what_happened: 一覧から外れた espanso トグルの枠はキーを保って一覧に戻すプランだったが、最初の空き枠で検索を終える実装にした。空き枠より大きい番号の登録（`custom100` を除く）を見落とし、二重に登録する状態だった。PR 本文の逸脱欄には「none」と書いた。
root_cause: 仕様に従わなかった
impact: レビュー1回分の差し戻し。検索範囲を `custom0`〜`custom100` に広げ、テストを追加した。残る上限は PR の逸脱欄に記載したが、再承認は得ていない。
preventable_by: skill_change
improvement: task Phase 1 の検証で、プランの「変更前 / 変更後」の各行に、対応するコードとテストを1つずつ割り当てて確認する。
status: open

### 2026-12-24-03 README のテスト一覧に新しいテストを追加しなかった
date: 2026-12-24
agent: 親
workflow: docs-sync
step: docs-sync Phase 2（README.md 更新要否の判定）
issue_pr: #88 / PR #91
category: other
detected_by: reviewer
what_happened: 新しいテストを `docs/L2_development/test.md` と `repo.profile.json` に追加したが、同じコマンド一覧を持つ `README.md` の Testing 欄には追加しなかった。
root_cause: 仕様に従わなかった
impact: レビュー1回分の差し戻し。
preventable_by: skill_change
improvement: docs-sync Phase 2 で、追加・削除したコマンドと同種の既存コマンドを docs と README.md から検索し、記載箇所をすべて更新対象に含める。
status: open
