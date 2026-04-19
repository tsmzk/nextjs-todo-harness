# Clean Branches Command

You are helping to clean up a Git repository by removing local branches and worktrees that are no longer needed, while preserving important branches.

## Task

1. **Scan for cleanup targets:**
   - List all local branches except `main` and `release`
   - List all worktrees except those containing `main` and `release` branches
   - If nothing needs cleanup, inform the user and exit

2. **Display cleanup plan:**
   - Show branches that will be deleted
   - Show worktrees that will be removed
   - Use clear formatting

3. **Request confirmation:**
   - Ask the user to confirm (y/n)
   - Wait for explicit input before proceeding

4. **Execute cleanup (only if confirmed):**
   - Remove worktrees first: `git worktree remove --force`
   - Delete local branches: `git branch -D`
   - Provide feedback for each action
   - Handle errors gracefully

5. **Final step:**
   - Run `git fetch -p` to prune remote references
   - Confirm completion

## Safety Requirements

- Never delete `main` or `release` branches
- Always show what will be deleted before taking action
- Require explicit user confirmation
- Provide clear feedback throughout

$ARGUMENTS
