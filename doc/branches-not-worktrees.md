# Branches, not worktrees

## 1. Summary

Every live prompt, project rule and skill of this repo now works with a plain branch in the project folder instead of a git worktree. Only text files changed; no app code. `bin/rails test` passes. The new workflow has not been run from start to finish in the project folder yet.

## 2. Timeline

1. **2026-12-22, the owner:** "I will not work with worktrees anymore. Please update all the prompts and skills I created by removing the worktrees mentions and have it work by creating branches instead", and "make all my skills coherent with this new approach". Every mention in the repo was listed, the instructions were separated from the records of past work, and the instructions were rewritten.
2. **The owner:** "Finalize it". The branch was renamed from `claude/worktrees-to-branches-05a38b` to `branches-not-worktrees`, the tests were run and this doc was written.

## 3. Starting point

- `CLAUDE.md` and `doc/Prompt/project-context.md` told every session to work under `.claude/worktrees/<branch>` and to leave the main folder alone (the rule of 2026-11-16).
- `finalize-branch` recorded two folders (`MAIN` and `HERE`), was forbidden to write in the main folder, and deleted the worktree as its last step.
- `investigate-issues` and `plan-features` handed over to "a worktree and branch named for the work".
- Two prompts carried worktree instructions of their own.

Removing the word was not enough: the rules that protected the main folder contradict working in it, so they had to be turned around.

## 4. Changes

### Project rules (`CLAUDE.md`, `doc/Prompt/project-context.md`)

- **Before:** `git worktree add .claude/worktrees/<branch> -b <branch> master`, and leave the main checkout alone.
- **After:** `git switch -c <branch> master` in the project folder before the first edit. If the folder has uncommitted changes Claude did not make, or another branch is checked out, Claude asks before switching. Never edit or commit on `master`.
- **Why:** the folder is now shared by the owner and Claude, so switching carelessly could mix up or disturb the owner's own edits.
- The server rule now says a server in the folder shows the branch that is checked out, so that branch stays checked out for the owner to test. A server of Claude's own uses a port other than 3000.
- The database rule now says every branch uses the same development database.
- "Where to start" in `project-context.md` includes creating the branch.

### `finalize-branch`

- The step that deleted the worktree is gone, and the report is now step 6. `MAIN` and `HERE` are gone.
- It never switches branch: the finalized branch stays checked out.
- `git add -A` became `git add <files of this work>`, followed by `git diff --cached --stat`. **Why:** in a shared folder, `git add -A` would commit the owner's unfinished edits too.
- It never discards, stashes or commits changes that are not part of the work, and asks before committing `Features.md` or `Issues.md` when the owner has uncommitted edits there.
- When the work sits uncommitted on `master`, it offers `git switch -c <branch>` instead of only stopping.
- The commands for after the merge are now `git switch DEFAULT`, then `git pull origin DEFAULT`. **Why:** the work's branch is checked out at that point, so a pull alone would bring `master` into it.

### `investigate-issues` and `plan-features`

- "No worktree or branch is needed" became "no branch is needed: leave the checked-out branch as it is".
- "Never write to the main checkout" was removed; both skills already forbid editing any file.
- The hand over creates a branch from `master` in the project folder.

### Prompts

- `doc/Prompt/home-page-overview-context.md`: "Do not remove this worktree or finalize" became "Do not finalize", and "in the owner's main folder" became "for the owner".
- `doc/design-audit/HANDOVER-PROMPT.md`: the working rule, the base of its paths and two descriptions. Only its own text changed, not the reports embedded in it.

## 5. Decisions

- **Records were left alone.** The other `doc/<branch>.md` files, the audit evidence and the reports embedded in the handover prompt say what happened at the time. Rewriting them would make them false.
- **One mention stays in `CLAUDE.md` and one in `project-context.md`,** saying not to use worktrees. Without it, a session could create one by default.
- **`/.claude/worktrees/` stays in `.gitignore`.** Older worktree folders are still on disk, and without the line they would show up as untracked.
- **Installed third-party skills were not edited** (`impeccable`, `security-audit`, `improve-animations`). The owner asked for the skills they created.
- **Claude creates the branch** (assumption, from "have it work by creating branches instead").
- **This branch was finalized with the updated skill,** so the worktree this session ran in was not deleted.

## 6. How it works now

1. Claude reads `git status` and the current branch in the project folder.
2. On a clean `master` it runs `git switch -c <branch> master`; otherwise it asks, or carries on if the branch is already this work's.
3. The owner tests with `rails s` in the same folder.
4. When asked, `finalize-branch` runs the tests, writes the doc, commits this work's files, pushes and opens a pull request.
5. The owner merges, then runs `git switch master` and `git pull origin master`.

## 7. Tests and verification

- `bin/rails test`: 247 runs, 3105 assertions, 0 failures, 0 errors, 0 skips.
- A search of `CLAUDE.md`, `.claude`, `doc/Prompt` and `README.md` finds worktrees only in the two rules that forbid them.
- `git diff --check` reported nothing.
- Not run: rubocop and brakeman locally (no Ruby changed), and the updated skills in the project folder itself.

## 8. Every file changed

Eight files.

- `CLAUDE.md`: the branch, server and database rules.
- `.claude/skills/finalize-branch/SKILL.md`: works on a branch in the shared folder, no worktree step.
- `.claude/skills/investigate-issues/SKILL.md`: rules and hand over.
- `.claude/skills/plan-features/SKILL.md`: rules and hand over.
- `doc/Prompt/project-context.md`: the working rules and where to start.
- `doc/Prompt/home-page-overview-context.md`: two working rules.
- `doc/design-audit/HANDOVER-PROMPT.md`: the working rule and three descriptions.
- `doc/branches-not-worktrees.md`: this doc.

No item in `Features.md` or `Issues.md` covers this work, so none was moved and no potential issue was added.

## 9. Known gaps

- Until this is merged and pulled, sessions in the project folder still load the old rules and the old skill.
- The Claude app can still open a session in a worktree of its own; these files cannot turn that off.
- Two sessions cannot work on different branches at the same time, because they share one folder.
- Ten older worktrees are still on disk. Their commits are all in `master`; two of them (`fitness-workout-tracker-740ac1` and `handoff-review-issue-plan-bff4be`) have one uncommitted file each.
- The checksum list in `HANDOVER-PROMPT.md` does not match `doc/design-audit/README.md`. This branch did not touch that README.
