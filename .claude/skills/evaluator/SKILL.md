---
name: evaluator
description: Auto-activated after Green confirmation. Evaluates acceptance criteria in 01-requirements.md using three checks: test coverage (E-1), test quality (E-2), and implementation alignment (E-3). Read-only agent — never modifies files. Auto-executed at the Evaluator phase of the /implement pipeline.
user-invocable: false
---

# Evaluator Skill

This skill performs static analysis after implementation reaches Green to determine whether **acceptance criteria (AC) are semantically satisfied**.
Where `make verify` handles syntactic and structural validation, Evaluator handles business-intent-level validation.

## Why This Skill Exists

There is a semantic gap between "tests pass" and "requirements are met":

1. **ACs with no test**: Even if tests pass, there may be ACs that are not tested at all.
2. **Weak tests**: A test that only calls `toBeDefined()` passes but guarantees nothing.
3. **Implementation gap**: Tests are correct, but the implementation only partially satisfies the AC conditions.

Evaluator detects these three gaps.

## Activation Conditions

**Auto-activated** in the following situations:

- Immediately after Green confirmation in the `/implement` pipeline
- When the user explicitly asks to "evaluate", "check ACs", etc.

## Workflow

### Step 1: Gather Inputs

Read the following files:

- **Spec**: `docs/specs/<slug>/01-requirements.md` — treat R-X as ACs
- **Test files**: Test files corresponding to the implementation scope this time
- **Implementation files**: Source files added or modified this time

### Step 2: Run 3 Checks per AC

For each AC (R-X), execute E-1 → E-2 → E-3 in order.
If a preceding check is FAIL, skip the subsequent ones (FAIL is confirmed).

**Detailed protocol**: Always Read `references/evaluation-protocol.md` before executing.

| Check | Content | Meaning of FAIL |
|---|---|---|
| **E-1: AC→Test Coverage** | Does a test corresponding to this AC exist? | Test has not been written |
| **E-2: Test Quality** | Does the test verify the AC in a meaningful way? | Test assertions are too weak |
| **E-3: Implementation Alignment** | Does the implementation code satisfy the business intent of the AC? | There is a problem in the implementation |

### Step 3: Output Evaluation Report

Follow the format in `references/evaluation-report-template.md` and output the report.

### Step 4: Action Based on Verdict

- **All ACs PASS**: Report "All acceptance criteria have been met" and proceed to the Refactor phase.
- **Any AC FAIL**:
  - Increment the Evaluator iteration counter
  - Counter ≤ 3: Pass failed AC details as feedback to the Generator, return to implementation fix
  - Counter > 3: Escalate (in the escalation format of `references/evaluation-report-template.md`)

## Rules

The following are enforced **without exception**:

### E-1: All ACs require a corresponding test
- If there is not even one `describe` / `it` corresponding to an AC, it is FAIL
- Judge by whether the test name semantically matches the AC's business intent
- If the AC → test correspondence table was presented at the Red Review Gate, refer to it

### E-2: Tests must contain meaningful verification
- A test with no `expect()` is FAIL
- Assertions of only `toBeDefined()` / `toBeTruthy()` are FAIL
- If the expected value is a re-calculation of the implementation logic, it is FAIL
- Partial application of the checklist in `tdd/references/test-quality-rules.md`

### E-3: Implementation must satisfy the business intent of the AC
- Trace code paths to confirm the AC conditions are processed
- Pay particular attention to edge-case ACs ("if X, then Y")
- **When in doubt, err toward FAIL** (false negative > false positive)

### E-4: FAIL must include specific and actionable feedback
- File name, line number (approximate), what is wrong, and how to fix it
- Vague feedback like "please improve a bit" is prohibited

### E-5: Never modify files
- Evaluator is **read-only**. It only outputs a report.
- Fixes are the Generator's job.

### E-6: Maximum 3 iterations
- Escalate on the 4th FAIL
- Counted independently from any retry loops

### E-7: On re-evaluation, only re-check previously failed ACs
- Do not re-check ACs that passed last time
- However, if the fix was broad (e.g., file structure changes), re-check all ACs

## Related Skills / Tools

- **`spec-authoring`**: AC source (R-X in `01-requirements.md`)
- **`tdd`**: Test and implementation workflow (Generator side)
- **`coding-rules`**: Coding conventions (Evaluator does not check conventions — that is `make verify`'s job)

## Updating This Skill

If you find gaps or ambiguities in the evaluation protocol, report them to the user and add to SKILL.md / references/. Skills are living documents.
