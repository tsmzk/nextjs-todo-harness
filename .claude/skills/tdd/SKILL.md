---
name: tdd
description: Use this skill when implementing new functionality, fixing bugs that need test coverage, or modifying existing code that requires tests. Enforces strict Test-Driven Development order: interface (if applicable) → test → Red verification → human review gate → minimum implementation → Green → refactor → make verify. The Red Review Gate is a MANDATORY human approval step that the AI MUST NOT auto-approve, skip, or bypass under any circumstances. Auto-activated when the user asks to implement, build, fix, or add functionality, or when AI is about to write a `*.test.ts` / `*.test.tsx` / `*.spec.ts` file.
user-invocable: false
---

# TDD Workflow Skill

This skill defines the **Test-Driven Development** workflow that must be followed when implementing new features, fixing bugs, or modifying existing code.
The core of this workflow is the **Red Review Gate** — a mandatory human approval checkpoint that the AI must never auto-approve or skip.

## Why This Skill Exists

When AI writes code without constraints, the following problems arise:

1. **Self-grading problem**: AI writes the implementation first, then writes tests that conveniently pass it.
2. **Weak assertions problem**: AI writes tests that "just pass" with minimal assertions (e.g., `expect(result).toBeDefined()`).
3. **Misunderstood requirements problem**: AI writes tests, but misunderstands what was actually required.

These problems cannot be detected by the AI itself. Both **test-first ordering** (problem 1) and **human test review** (problems 2 and 3) are mandatory.

## Activation Conditions

Auto-activated in any of the following situations:

- User asks to "implement X", "add X feature", or "fix X bug"
- Adding new logic to existing code
- AI is about to create a new test file (`*.test.ts`, `*.test.tsx`, `*.spec.ts`)
- AI is about to modify (add to or change) existing tests
- User explicitly says "proceed with TDD"

## Workflow (Red → Green → Refactor)

### Step 1: Clarify Requirements

Clarify what needs to be implemented.

- **When a spec document exists**: Read `docs/specs/<...>/01-requirements.md` and identify the corresponding R-X items.
- **When no spec document exists**: Confirm requirements verbally with the user. For simple requirements you may proceed without a spec, but if there are 3 or more requirements, draft a spec following the `spec-authoring` skill.
- **For bug fixes**: Clearly define the "reproduction conditions" and "expected behavior" — these become the regression test specification.

### Step 2: Identify the Test Target

- Which layer to test (Server Action / lib function / RSC / Client Component / Hook)
- Which file path to place the test in (follow existing patterns)
- Always Read existing tests in the same directory as reference

### Step 3: Define Interface (only when applicable)

For code that will have a clear request/response contract (e.g., a `lib/` function):
- Write the function signature first
- Define Request / Response types if needed
- Do not write the implementation yet

Skip this step for code without a meaningful interface (simple event handlers, etc.).

### Step 4: Write Tests

- Create or edit the target test file
- **Write one test per R-1, R-2, ... requirement**
- Also cover edge cases and error paths
- **Write describe/it descriptions in Japanese** (e.g., `完了済み TODO をまとめて表示する`)
- Write assertions with concrete expected values (avoid overuse of `toBeDefined()`)
- Detailed rules: **`references/test-quality-rules.md`**

### Step 5: Run Tests → Confirm Red

```bash
pnpm exec vitest run <test-file-path>
```

- **Confirm that tests are failing (Red)**
- If tests are not Red, investigate:
  - Syntax error → fix and re-run
  - Accidentally Green (empty test, no assertions, implementation already exists) → review the tests
- Never proceed to the next step without confirming Red (skipping this causes tests to lie later)

### Step 6: ★★★ Red Review Gate (mandatory — AI must not auto-approve) ★★★

**Detailed protocol**: Always Read **`references/red-review-gate.md`** before executing this step.

Key points:
- Show the user the complete test file contents
- Explain in one line what each test case guarantees
- Explicitly state which requirement (R-X) each test corresponds to
- Wait for the user's decision
- **AI must not auto-approve**
- Do not proceed to Step 7 until the user explicitly responds with "OK", "approved", "proceed", etc.
- If the user points out changes, return to Step 4, revise the tests, re-confirm Red, then return to this gate

**⚠ CRITICAL: If this gate is skipped and implementation proceeds, that implementation is invalid.**
**Immediately after writing tests, always execute "present to user → wait for approval." Never decide to proceed on your own.**

### Step 7: Minimum Implementation → Green

- **Write only the minimum code needed to make tests pass**
- No over-engineering
- Do not refactor unrelated areas "while you're at it"
- Do not pre-implement "features that might be needed in the future" (YAGNI)
- Follow coding conventions (`coding-rules` skill)

### Step 8: Run Tests → Confirm Green

```bash
pnpm exec vitest run <test-file-path>
```

- Confirm all tests pass (Green)
- If still Red, fix the implementation and re-run. Never modify the tests.
- If it still fails after a few iterations, pause and reconsider the design.

### Step 9: Refactor (optional but recommended)

Once the implementation works, clean up the code.
- **Detailed rules**: **`references/refactor-rules.md`**
- Allowed: rename / extract / early return / remove duplication / extract magic numbers
- Not allowed: add new features / change API / weaken tests / modify unrelated code
- After refactoring, re-run tests → confirm still Green

Skip this step if the code is already clean enough.

### Step 10: Final Check with `make verify`

```bash
make verify
```

- All of biome / tsc / vitest / **escape-fix** must pass
- If escape-fix denies, it is a sign of "escape fixes" → return to Step 7 and implement properly
- Do not report completion until everything passes

### Step 11: Report Completion to User

- Show the list of added tests / added or changed code in tree format
- Show again in one line what each test guarantees
- Confirm with the user what comes next (commit / another implementation / done)
- AI must not commit autonomously

## Strict Rules

The following are enforced **without exception**:

1. **Never write implementation before tests**
2. **AI must never skip or auto-approve the Red Review Gate**
3. **Write only the minimum implementation** (no over-engineering)
4. **Never add new features in the Refactor phase**
5. **Never report completion while `make verify` is not fully passing**
6. **If escape-fix denies, fix it properly — do not take shortcuts**
7. **AI must never commit or push autonomously**
8. **Never write spec numbers (R-X) in implementation code comments**. R-X references belong only in test describe/it names and spec documents.
9. **Never modify test files to make them pass** (see `references/test-quality-rules.md` for why)

## Related Skills / Tools

- **`spec-authoring`**: Source of requirements (R-X in `docs/specs/<...>/01-requirements.md`)
- **`coding-rules`**: Coding conventions during implementation (always auto-injected)
- **`evaluator`**: Post-Green acceptance criteria validation
- **`make verify`** (`scripts/verify-changed.sh`): Diff-based validation of biome / tsc / vitest / escape-fix
- **`scripts/check-escape-fixes.sh`**: Escape fix detection (auto-executed within verify)

## Application to Existing Code

This skill applies to both new code and existing code:
- **New feature addition**: Execute the full workflow
- **Bug fix**: Follow TDD with "reproduce test → fix implementation" order (Step 6 gate is mandatory)
- **Refactoring**: Given existing tests are Green, perform Refactor only. Test steps may be skipped if no new tests are needed.

## Updating This Skill

If you find gaps or ambiguities in the workflow or gate protocols, report them to the user and add to SKILL.md / references/. Skills are living documents.
