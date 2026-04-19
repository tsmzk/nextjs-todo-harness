---
name: spec-authoring
description: Use this skill when creating, editing, or reviewing specification documents under docs/specs/. Provides the strict rules for writing 01-requirements.md (business language only, no technical terms), 02-backend.md (file tree format, no code details, ADR only when truly needed), and 03-frontend.md (with No implement marker pattern). Also defines the brainstorming protocol for vague requests and the workflow for generating new spec directories. Auto-activated when the user asks to create/draft/design a spec, when starting a new feature with "create a spec for X", when brainstorming requirements, or when reading/editing files under docs/specs/.
user-invocable: false
---

# Spec Authoring Rules

This skill defines the conventions for writing and editing specification documents under `docs/specs/`, and the workflow for generating new spec directories.
It also includes the brainstorming protocol for turning vague requests into concrete requirements.

## Activation Conditions

This skill should auto-activate in the following situations:

- User asks to "write a spec", "draft a spec for X", or "organize requirements"
- User says "I want to add a new feature X" and is starting from the design phase
- User starts discussing requirements with "let's brainstorm" or "let's think through this together"
- About to Read / Edit / Write files under `docs/specs/`
- Updating an existing spec

## File Structure (Background Knowledge)

```
docs/specs/
├── _templates/                       ← Always reference on activation. Do not copy; understand the template structure and write by hand.
│   ├── 01-requirements.md
│   ├── 02-backend.md
│   └── 03-frontend.md
└── <YYYY-MM-DD>-<slug>/              ← Actual specs go here
    ├── 01-requirements.md
    ├── 02-backend.md
    └── 03-frontend.md
```

## Workflow (Creating a New Spec)

> **There are 2 approval gates in this skill's scope: Gate 1a (requirements) and Gate 1c (design review).**
> AI writes 02-backend.md / 03-frontend.md autonomously.
> However, after finishing, Gate 1c must be executed — present the design to the human and obtain approval before proceeding to the implementation phase.

### Step 0: Brainstorming (conditional)

A conversation phase to organize requirements together before writing the spec, when the user's input is vague.

- **Activation condition**: Fewer than 2 concrete requirements / vague keywords / explicit user request
- **Skip condition**: GitHub Issue is clear / user has already listed R-X items / user says "no brainstorming needed"
- Conversation only. **Do not write any files**
- Maximum 3 rounds (to prevent endless loops)
- Detailed protocol: `references/00-brainstorm-rules.md`

After brainstorming ends, transition to Step 1.

### Step 1: Determine Directory (autonomous)
- Slug: kebab-case, a short name that captures the essence of the requirements (e.g., `completed-todo-grouping`, `due-date-sorting`)
- Date: today's date (YYYY-MM-DD) — always confirm from env, do not guess
- Path: `docs/specs/<YYYY-MM-DD>-<slug>/`
- Create the directory (`mkdir -p`)

### Step 2: Draft 01-requirements.md → ★ Gate 1a: Requirements Approval ★
- **Reference** `_templates/01-requirements.md` (Read it, do not copy)
- Write out the information gathered from the user in business vocabulary
- Set frontmatter status to `in-review`
- Show the content to the user and **wait for explicit approval**
- Detailed rules: `references/01-requirements-rules.md`

**Important**: Do not proceed to Step 3 until the user says "OK".
If the user requests changes, repeat this step.

### Step 3: Draft 02-backend.md (autonomous)
- Reference `_templates/02-backend.md`
- Describe how to technically implement the requirements confirmed in 01 (R-1, R-2, ...)
- File lists **must be in tree format**
- ADR only for **truly important decisions**
- If a requirement is unrelated to the backend (e.g., UI text change), use the `No implement.` pattern
- For this project, "backend" means: Server Actions, Route Handlers, and code under `lib/`
- Detailed rules: `references/02-backend-rules.md`
- Proceed to Step 4 when done.

### Step 4: Draft 03-frontend.md (autonomous)
- Reference `_templates/03-frontend.md`
- Follow the same conventions
- Describe RSC (Server Component) / Client Component boundaries, state management approach, and UX
- If a requirement is backend-only, use the `No implement.` pattern
- Detailed rules: `references/03-frontend-rules.md`
- Proceed to Step 5 when done.

### Step 5: ★ Gate 1c: Design Review ★

After finishing 02-backend.md / 03-frontend.md, this Gate **must** be executed before proceeding to implementation.

- Read 02-backend.md and 03-frontend.md to understand the latest content
- Present to the user using the **mandatory format** in `references/design-review-gate.md`
- **Wait for the user's explicit approval ("OK", "proceed", "approved", etc.)**
- Must not proceed to the implementation phase (`tdd` skill) without approval
- If changes are requested, modify the relevant file and re-present (no limit on cycles)
- Detailed protocol: `references/design-review-gate.md`

## Detailed Rules per File

Detailed rules (good examples / bad examples / decision guidance for ambiguous cases) are in references/.
**Always Read the corresponding reference before drafting**:

- `references/00-brainstorm-rules.md` ← Brainstorming protocol, round structure, prohibited actions
- `references/01-requirements-rules.md` ← Business vocabulary rules, prohibited technical terms list, frontmatter spec
- `references/02-backend-rules.md` ← Tree format, ADR selection criteria, no-code principle
- `references/03-frontend-rules.md` ← Same as above + exact notation for No implement pattern
- `references/design-review-gate.md` ← Gate 1c protocol and mandatory format

## Prohibited Actions in All Files

- Do not write TypeScript / Zod / SQL code blocks (code is reviewed in code review)
  - Exception: extremely short signatures (1–2 lines) within an ADR to illustrate options
- Do not write coding convention checklists (the `coding-rules` skill is always injected)
- Do not write "just in case" incremental implementation plans (mention only within ADR for large requirements)
- Do not write overall architecture diagrams (file tree suffices)
- Do not create 04-* or beyond (01–03 is the maximum in this project's scope)

## Fixed File Names

File names within a spec directory are fixed:
- `01-requirements.md`
- `02-backend.md`
- `03-frontend.md`

Do not use other names. Do not change the numbers. Do not add subdirectories.

## Editing an Existing Spec

- If you find entries that violate the above rules while editing, propose to fix them as part of the edit.
- Update the frontmatter `status` appropriately:
  - `draft` → being drafted
  - `in-review` → awaiting user review
  - `approved` → approved, implementation in progress
  - `implemented` → implementation complete
  - `not-applicable` → not applicable (for No implement)
  - `reverted` → implemented but rolled back

## Updating This Skill

If you find gaps or ambiguities in the rules of this skill, report them to the user and add to SKILL.md or references/. Skills are living documents.
