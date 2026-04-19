---
description: 要件→設計→TDD→評価→検証→コミットを一気通貫で実行する統合コマンド
---

You are orchestrating the full implementation pipeline for a feature or bug fix.
This command chains harness skills into a single flow using the **Planner / Generator / Evaluator** architecture.

## Architecture Overview

```
Phase A: Planner Agent (spec-authoring)
  (必要時) 壁打ち → 要件起案 → ★ Gate 1a ★ → 設計 → ★ Gate 1c ★

Phase B: Generator Agent (tdd)
  テスト作成 → Red 確認 → ★ Gate 2 (Red Review) ★ → 実装 → Green 確認

Phase C: Evaluator Agent (evaluator)
  受入基準の意味的評価 (E-1/E-2/E-3) → PASS または Generator 修正ループ (max 3)

Phase E: Finalize
  Refactor → make verify → Report → Commit
```

**人間の承認関門は 3 つ**: Gate 1a (要件承認) / Gate 1c (設計レビュー) / Gate 2 (Red Review)。
それ以外 (Evaluator 含む) はすべて自律実行。

## Agent Separation Principle

このパイプラインでは **Orchestrator (あなた自身)** が薄い調整役となり、
3 つの専門エージェントを **Task ツール (subagent) として別コンテキストで起動** する。

```
Orchestrator (あなた)
 ├─ 入力解析、Gate 1a/1c/2 の人間対話、Phase E の実行
 │
 ├─→ Planner Agent    … Phase A の自律作業 (spec 生成)
 ├─→ Generator Agent  … Phase B の自律作業 (テスト作成 / 実装)
 └─→ Evaluator Agent  … Phase C の評価
```

**なぜ分離するか:**
- **Planner**: 実装の都合に引きずられず、純粋にビジネス要件を構造化する
- **Generator**: Planner の推論過程に影響されず、テストと実装に集中する
- **Evaluator**: Generator 自身が書いたコードを自分で評価するセルフグレード問題を防ぐ

**オーケストレーターが直接担当するもの:**
- Step 0 (ブレインストーム): ユーザーとの対話が必要
- Gate 1a / 1c / 2: 人間の承認待ち
- Phase E (Finalize): verify / commit

**⚠ 禁止事項:**
- オーケストレーターが skill ファイルを自分で Read して、サブエージェントの仕事を代行すること
- 「サブエージェントを起動するまでもない」という自己判断での省略

## Input

Arguments passed to this command: `$ARGUMENTS`

- `$ARGUMENTS` が数字 (例: `42`) → GitHub issue 番号として扱う。`gh issue view $ARGUMENTS` で本文を取得。
- `$ARGUMENTS` がテキスト (例: `完了 TODO をまとめて表示`) → 自由記述の要件として扱う。
- `$ARGUMENTS` が空 → 何を実装するかユーザーに聞く。

## Pipeline

Execute the following steps in order. There are exactly **3 human gates** (Gate 1a / 1c / 2).
Everything between gates is autonomous. Do not ask for permission at intermediate steps.

---

### Phase A: Planner Agent (spec-authoring skill)

**Phase A はオーケストレーターが Gate を担当し、自律作業部分を Planner Agent に委譲する。**

0. **Brainstorm (conditional)** — *オーケストレーターが直接実行*:
   - 入力が曖昧 (要件が 2 つ未満 / 「改善したい」「なんとなく」等) なら:
     - `spec-authoring` skill の `references/00-brainstorm-rules.md` に従いブレインストーム開始
     - 3-5 個の質問を 1 ラウンドで行う (最大 3 ラウンド)
     - ユーザーが「まとめて」「書いて」「OK」と言ったら Step 1 へ
   - 入力が明確なら Step 1 へ直接進む

**Steps 1-3: Planner Agent に委譲** — 要件を spec ファイルに構造化する:

```
Task({
  subagent_type: "general-purpose",
  description: "Planner: <slug> 要件定義",
  prompt: "あなたは Planner Agent です。以下の入力から要件定義書を生成してください。
    .claude/skills/spec-authoring/ の SKILL.md と references/ を読んでルールに従うこと。
    - 入力: <要件テキスト or GitHub issue 本文>
    - slug: <slug>
    - spec ディレクトリ: docs/specs/<YYYY-MM-DD>-<slug>/
    - テンプレート: docs/specs/_templates/01-requirements.md
    Steps:
    1. slug からディレクトリを作成 (mkdir -p)
    2. 01-requirements.md を生成 (背景・課題 / R-1,R-2... / 懸念点・制約 / スコープ外)
    完了したら、生成した R-X の一覧を返してください。"
})
```

4. **★ Gate 1a: Requirements Approval ★** — *オーケストレーターが直接実行*:
   - Planner Agent が返した R-X 一覧と 01-requirements.md の内容をユーザーに提示
   - 明示的承認 ("OK", "approved", "進めて" 等) を待つ
   - 修正要求があれば反映し再提示 (軽微はオーケストレーター直接、大幅は Planner Agent 再起動)
   - **承認なしに Step 5 に進まない**

**Steps 5-6: Planner Agent に委譲** — 設計 spec 生成:

```
Task({
  subagent_type: "general-purpose",
  description: "Planner: <slug> 設計 spec 生成",
  prompt: "あなたは Planner Agent です。承認済みの要件に基づき設計ドキュメントを生成してください。
    .claude/skills/spec-authoring/ の SKILL.md と references/ を読んでルールに従うこと。
    - spec ディレクトリ: <spec ディレクトリパス>
    - 01-requirements.md は承認済み (Read して使用)
    Steps:
    5. 02-backend.md を生成 (ファイル tree 形式、コード詳細なし、バックエンド不要なら No implement.)
    6. 03-frontend.md を生成 (同上、フロントエンド不要なら No implement.)
    完了したら、生成ファイル一覧を返してください。"
})
```

7. **★ Gate 1c: Design Review Gate ★** — *オーケストレーターが直接実行*:
   - 02-backend.md と 03-frontend.md を Read して最新内容を把握
   - `spec-authoring` skill の `references/design-review-gate.md` の必須フォーマットで提示
   - 明示的承認を待つ
   - 承認なしに Phase B に進まない
   - 修正要求: 軽微は直接、大幅は Planner Agent を再起動

---

### Phase B: Generator Agent (tdd skill)

**Phase B は Gate 2 のみ人間対話。テスト作成と実装は Generator Agent に委譲する。**

8. **Steps 8-11: Generator Agent に委譲** — テスト作成 (Red 確認まで):

```
Task({
  subagent_type: "general-purpose",
  description: "Generator: <slug> テスト作成",
  prompt: "あなたは Generator Agent です。承認済みの設計に基づきテストを作成してください。
    .claude/skills/tdd/ の SKILL.md と references/ を読んでルールに従うこと。
    .claude/skills/coding-rules/ の規約を参照すること。
    - spec ディレクトリ: <spec ディレクトリパス>
    - 対象 R-X: <R-X 一覧>
    Steps:
    1. テスト対象の層を特定 (Server Action / lib / Component / Hook)
    2. テストファイルを作成/編集。describe/it は日本語。R-X ごとに最低 1 テスト。
    3. pnpm exec vitest run <test-file> で Red 確認
    4. Red でない場合は原因を調査して修正
    完了したら、作成したテストファイル一覧と各テストが保証する内容 (1 行ずつ) を返してください。
    ⚠ 実装は書かないこと。テストと Red 確認だけで停止する。"
})
```

12. **★ Gate 2: Red Review Gate ★** — *オーケストレーターが直接実行*:
    - `tdd` skill の `references/red-review-gate.md` の必須フォーマットで提示
    - テストファイルの完全な内容、各テストの 1 行説明、R-X との対応を明示
    - 明示的承認を待つ
    - **AI は絶対に自動承認しない**
    - 修正要求: 軽微は直接修正し再 Red 確認、大幅は Generator Agent 再起動

13. **Steps 13-15: Generator Agent に委譲** — 最小実装 + Green 確認:

```
Task({
  subagent_type: "general-purpose",
  description: "Generator: <slug> 実装",
  prompt: "あなたは Generator Agent です。承認済みのテストを満たす最小実装を書いてください。
    .claude/skills/tdd/ の SKILL.md と references/ を読んでルールに従うこと。
    .claude/skills/coding-rules/ の規約を参照すること。
    - spec ディレクトリ: <spec ディレクトリパス>
    - テストファイル: <テストファイルパス> (変更禁止)
    Steps:
    1. テストを Read して期待挙動を理解
    2. 最小実装を書く (YAGNI、over-engineering 禁止)
    3. pnpm exec vitest run <test-file> で Green 確認
    4. Green でない場合は実装を修正。テストは絶対に変更しない。
    完了したら、追加/変更したファイル一覧と Green サマリーを返してください。"
})
```

---

### Phase C: Evaluator Agent (evaluator skill)

16. **Steps 16-17: Evaluator Agent に委譲** — 受入基準の意味的評価:

```
Task({
  subagent_type: "general-purpose",
  description: "Evaluator: <slug>",
  prompt: "あなたは Evaluator Agent です。Generator の成果物を受入基準に対して評価してください。
    .claude/skills/evaluator/ の SKILL.md と references/ を読んでルールに従うこと。
    - spec ディレクトリ: <spec ディレクトリパス>
    - 受入基準: 01-requirements.md の R-X を AC として扱う
    - テストファイル: <テストファイルパス>
    - 実装ファイル: <実装ファイルパス>
    E-1 (AC→Test Coverage) → E-2 (Test Quality) → E-3 (Implementation Alignment) を順に評価し、
    references/evaluation-report-template.md のフォーマットでレポート出力してください。
    Evaluator は read-only。ファイル変更は一切しない。"
})
```

- Evaluator の結果を受け取り:
  - **全 AC が PASS** → Phase E へ
  - **いずれか FAIL**:
    - Evaluator iteration counter を +1
    - counter ≤ 3: Evaluator の具体的フィードバックを Generator に渡して Step 13 に戻る
    - counter > 3: `references/evaluation-report-template.md` のエスカレーション形式で人間に報告

---

### Phase E: Finalize

18. **Refactor (optional)** — `tdd` skill の `references/refactor-rules.md` に従う。各リファクタ後にテスト再実行。

19. **`make verify`** — 全 4 チェック (biome / tsc / vitest / escape-fix) を pass させる。失敗したら原因を特定し、Generator Agent を再起動して修正を依頼する。

20. **Report completion**:
    - 追加/変更ファイルを tree 形式で表示
    - テストサマリ (N tests passed)
    - Evaluator 結果 (PASS / skipped)
    - make verify 結果

21. **Commit (ユーザー確認後)**:
    - **関連ファイルのみ stage** (`git add -A` 禁止)
    - 日本語で descriptive なコミットメッセージ
    - `Co-Authored-By: Claude <noreply@anthropic.com>` trailer を含める
    - **push は明示的依頼がある時のみ**

22. **(Optional) Draft PR** — ユーザーが「PR も作って」と言った場合のみ `gh pr create --draft`。

---

## Rules

- **3 gates のみ**: Gate 1a (Step 4) / Gate 1c (Step 7) / Gate 2 (Step 12)。それ以外は自律。
- **省略禁止**: 小さい機能でも Planner → Generator → Evaluator → verify を通す。
- **自動 commit 禁止**: ユーザーが「commit」等と言うまで Step 21 に進まない。
- **自動 push 禁止**: 明示的指示なしに push しない。
- **全 skill に従う**: spec-authoring, tdd, evaluator, coding-rules。
- **escape-fix を尊重**: `check-escape-fixes.sh` が deny したら即エスカレーション。
- **3 エージェント分離は必須**: Planner / Generator / Evaluator はそれぞれ Task ツールで別コンテキスト起動。オーケストレーターが skill ファイルを Read して代行することは禁止。
- **Evaluator は自律実行**: 人間の承認関門なし。max 3 iteration で収束しなければエスカレーション。
- **Evaluator はファイル変更しない**: 読み取りとレポート出力のみ。修正は Generator が担当。

## Error Handling

- **GitHub issue not found**: ユーザーに正しい番号または自由記述入力を求める。
- **`gh` CLI not available**: 自由記述入力モードにフォールバックし、ユーザーに伝える。
- **Spec directory already exists**: 上書きか既存使用かをユーザーに確認。
- **Branch is main/master/release**: hooks が Edit/Write を deny する。先に feature branch へ移動するよう伝える。

## Observability (optional)

Step 20 完了後に `.claude/logs/implement-log.jsonl` へ 1 行追記する:

```bash
echo '{"date":"<YYYY-MM-DD>","slug":"<slug>","result":"<success|escalated>","evaluator":{"ran":true,"iterations":<N>,"passedACs":<N>,"totalACs":<N>},"notes":""}' >> .claude/logs/implement-log.jsonl
```

メトリクスが不要なら省略可。
