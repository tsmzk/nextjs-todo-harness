---
status: draft
date: YYYY-MM-DD
related_requirements:
  - R-1
  - R-2
---

# 03-frontend: <機能名>

## 新規 / 変更ファイル

```
app/
└── <path>/
    └── page.tsx           [EDIT]  <1 行説明>
components/
├── <Name>.tsx             [NEW]   <1 行説明>
└── <Name>.tsx             [EDIT]  <1 行説明>
```

## RSC / Client Component 境界

- `<file-path>` → **RSC** / **Client** — <理由を 1 行>
- `<file-path>` → **RSC** / **Client** — <同>

## 状態管理

- <どこに状態を持つか>
- <再検証は revalidatePath か、useState 等か>

## 画面構造

(必要なら ASCII スケッチ 1 個まで)

```
<画面のイメージ>
```

## インタラクション

| 操作 | 反応 |
|---|---|
| <ユーザー操作> | <画面の反応> |
| <...> | <...> |

## テスト対象

- `<file-path>` — <テストの種類> (<対応 R-X>)

## (No implement. パターン使用時)

### R-X: <要件名>

No implement. <理由を 1 文で>
