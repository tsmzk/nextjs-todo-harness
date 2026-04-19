---
name: coding-rules
description: This skill should be used when implementing code, reviewing code, adding features, fixing bugs, or writing any TypeScript code in this project. It provides the project's mandatory coding conventions and architectural rules that must be followed. Automatically activated during code generation and modification tasks.
user-invocable: false
---

# Next.js TODO — Coding Rules

This project enforces strict coding conventions. All generated and modified code must comply.

## Quick Reference - Critical Rules

### Prohibited Patterns

| Pattern | Rule | Alternative |
|---------|------|-------------|
| `new Date()` | Prohibited | `dayjs()` |
| `switch-case` | Prohibited | `if-return` (early return) |
| Nested `if-else` | Prohibited | `if-return` (early return) |
| `let` | Avoid | `const` (use `let` only when reassignment is unavoidable) |
| `Array<T>` | Prohibited | `T[]` |
| `as any` / `as unknown` | Prohibited | Define proper types. Use `z.infer` from Zod schemas. |
| `@ts-ignore` / `@ts-expect-error` | Prohibited | Fix the underlying type issue |
| `try-catch` in `lib/` or Server Actions | Prohibited | Let errors propagate to the framework boundary |
| `!` non-null assertion | Prohibited | Use type narrowing or explicit null check |
| Dev server startup (`pnpm dev`, `next dev`, etc.) | Prohibited | Never start dev servers. User handles runtime verification. |

### Mandatory Patterns

| Pattern | Rule |
|---------|------|
| RSC first | Default to Server Components. Add `'use client'` only when needed (event handlers, useState, browser APIs). |
| Zod validation | Server Action inputs MUST have Zod schemas. Use `z.infer<typeof schema>` for types. |
| Server Action return type | `{ ok: true, data: T } \| { ok: false, error: string }` (discriminated union) |
| `revalidatePath` after mutations | Every mutation Server Action must call `revalidatePath` on affected routes |
| Pure functions in `lib/` | `lib/` functions take inputs and return outputs. No side effects except in explicitly named store/repository functions. |

## Rule Categories

For detailed rules with examples, consult the following reference files:

### Control Flow & Variable Rules
**`references/control-flow-rules.md`** — switch/if-else prohibition, early return pattern, const-first variable declarations, array notation rules.

### Error Handling Policy
**`references/error-handling-policy.md`** — Where try-catch is prohibited, where it is allowed, how errors propagate.

### RSC / Client Component Boundary
**`references/rsc-client-rules.md`** — When to use `'use client'`, how to structure the component tree, prop serialization constraints.

### Server Action Rules
**`references/server-action-rules.md`** — Zod validation, return type shape, `revalidatePath` discipline, error handling inside actions.

### Data & Date Handling
**`references/data-type-rules.md`** — dayjs usage, date formatting, Zod schemas as single source of truth.

## Examples

- `examples/good-server-action.ts` — Example of a well-structured Server Action
- `examples/good-lib-function.ts` — Example of a pure `lib/` function with proper types
