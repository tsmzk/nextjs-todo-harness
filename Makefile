.PHONY: help verify verify-branch check-all test typecheck lint lint-fix install clean

help:
	@echo "Available commands:"
	@echo "  verify         - Fast diff-based check (biome + tsc + vitest + escape-fix) on uncommitted changes"
	@echo "  verify-branch  - Same, scoped to current branch vs main"
	@echo "  check-all      - Full check: lint + typecheck + all tests (slowest)"
	@echo "  test           - Run all tests"
	@echo "  typecheck      - Run tsc --noEmit"
	@echo "  lint           - Run biome check"
	@echo "  lint-fix       - Run biome check --write"
	@echo "  install        - Install dependencies"
	@echo "  clean          - Remove node_modules, .next, coverage, dist"

# Diff-based fast verification (preferred during development)
verify:
	@./scripts/verify-changed.sh --uncommitted

verify-branch:
	@./scripts/verify-changed.sh --branch

# Full check (slowest, run before major milestones)
check-all:
	@echo "🔍 Running full check..."
	pnpm check:all

test:
	pnpm test

typecheck:
	pnpm typecheck

lint:
	pnpm lint

lint-fix:
	pnpm lint:fix

install:
	pnpm install

clean:
	rm -rf node_modules .next dist coverage
