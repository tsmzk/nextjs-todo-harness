---
description: 差分ベースの高速検証 (biome / tsc / vitest / escape-fix) を変更ファイルだけに対して実行する
---

You are running the project's fast diff-based verification pipeline.

## What this command does

Run `scripts/verify-changed.sh` against the current changes. This is a **diff-aware** verifier that runs:

- **biome** on changed `.ts/.tsx/.js/.jsx/.json` files
- **tsc --noEmit** on the whole project (fast enough; no incremental option here)
- **vitest related --run** on tests related to changed `.ts/.tsx` files
- **check-escape-fixes.sh** on changed files

It is dramatically faster than `make check-all` because it only runs vitest/biome against the diff.

## Usage

The user invokes this as `/verify` with optional arguments. Default mode is `--uncommitted`.

Arguments passed to this command: `$ARGUMENTS`

## Steps to execute

1. **Pick the mode** based on `$ARGUMENTS`:
   - No arguments → `make verify` (uncommitted + untracked)
   - `branch` or `--branch` → `make verify-branch` (whole branch vs main)
   - `verbose` or `-v` → add `--verbose` (call `./scripts/verify-changed.sh --uncommitted --verbose`)
   - Otherwise → pass arguments through to `./scripts/verify-changed.sh`

2. **Run the command** via the Bash tool. Capture the exit code.

3. **Interpret the result**:
   - Exit 0 with "No changes detected" → tell the user and stop
   - Exit 0 with summary all OK → confirm everything passed
   - Exit 1 → identify which tool failed (biome / tsc / vitest / escape-fix) and offer to fix. **Do not auto-fix without confirming with the user first.**
   - Exit 2 → argument or precondition error. Report literally.

4. **Reporting style**:
   - Be terse.
   - Group failures by tool and quote the relevant lines.
   - Do **not** suggest `make check-all` as a workaround — that defeats the fast loop.

## Notes

- Read-only check (biome has `--write` but verify-changed.sh passes it explicitly for format fixes)
- Script location: `scripts/verify-changed.sh --help` for full options
