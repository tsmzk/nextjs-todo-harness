---
status: draft
date: YYYY-MM-DD
related_requirements:
  - R-1
  - R-2
---

# 02-backend: <機能名>

## 新規 / 変更ファイル

```
lib/
├── <file-name>.ts         [NEW]   <1 行説明>
└── <file-name>.ts         [EDIT]  <1 行説明>
app/
└── <path>/
    └── actions.ts         [NEW]   <1 行説明>
```

## データフロー

1. <処理の流れを番号付きで>
2. <...>

## ADR: <題名> (必要時のみ)

### 選択肢

- A: <選択肢>
- B: <選択肢>

### 決定

<A または B>

### 理由

<理由。必要なら 1-2 行のシグネチャを例示>

## テスト対象

- `<file-path>` — <テストの種類> (<対応 R-X>)

## (No implement. パターン使用時)

### R-X: <要件名>

No implement. <理由を 1 文で>
