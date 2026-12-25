# Placeholder emails in docs

## 1. Summary

`doc/live-user-seed-data.md` now names real users by a placeholder, `<owner email>` or `<other user email>`, instead of their email address. No app code changed.

## 2. Timeline

1. **2026-12-25, the owner** asked for this change. The whole repository was searched for personal addresses.
2. The plan was written and the owner approved it. The branch was created from `master` (`9d757da`).
3. The five lines were changed and the checks run.
4. **The owner:** "Finalize it". The checks were run again, this doc was written and the pull request opened.

## 3. Starting point

`doc/live-user-seed-data.md` tells how the owner's live account became the base data in `db/seeds/data.yml`, under the placeholder login `test@user.com`. The data file had no real address, but the doc about it did. The repository is public, so personal addresses do not belong in it.

## 4. Changes

Five lines of `doc/live-user-seed-data.md`:

| Line | What it is | Now |
|---|---|---|
| 14 | the list of the two live users | `<owner email>` and `<other user email>` |
| 15 | the owner's request, quoted | `<owner email>` |
| 88 | the command the data was dumped with | `SEED_USER="<owner email>"` |
| 98 | the check that the address is not in the data file | `grep "<owner email>" db/seeds/data.yml` |
| 129 | the command to refresh the data later | `SEED_USER="<owner email>"` |

## 5. Decisions

- **A placeholder that says whose address it is**, rather than a made-up address. The sentences and commands stay readable, and nobody takes it for a real login.
- **In backticks where it stands in a sentence** (line 15). GitHub reads a bare `<…>` as HTML and would hide it.
- **In quotes in the commands**, because the placeholder has a space.
- **Author credits in vendored files stay**, such as the ones in `vendor/javascript/sortablejs.js`. They belong to the library.
- **Nothing else in the doc was changed.**

## 6. How it works now

To refresh the base data from the live site, put the real address in place of `<owner email>` when running the command on line 129. It is typed in the terminal and not saved in the repository: `seed:dump` writes the login given in `SEED_EMAIL` instead.

## 7. Tests and verification

- A search of every text file for personal addresses, by the whole address and by the part before the `@`, finds only the vendored author credits. The other addresses are made up (`example.com`, `test@user.com` and the like).
- The 14 pictures in `doc/Features/Pics` were looked at: none shows a personal address. The pictures of the design audit were not looked at one by one; the scripts that took them sign in with made-up accounts.
- The changed sentences were rendered by GitHub's own Markdown service: every placeholder shows.
- `bin/rails test`: 251 runs, 3138 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 60 files, no offenses.
- `bundle exec brakeman`: 0 warnings.
- `bundle exec bundler-audit check --update`: no vulnerabilities found.

No test was added, because no code changed. The dump command was not run again.

## 8. Every file changed

Two files.

- `doc/live-user-seed-data.md`: the five lines.
- `doc/placeholder-emails-in-docs.md` (new): this doc.

No item in `Features.md` or `Issues.md` was moved, and no potential issue was added.

## 9. Known gaps

- Nothing checks new docs for personal addresses. Whoever writes one has to leave them out.
