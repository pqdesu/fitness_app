# Update bootsnap and rdoc

## 1. Summary

Updates two gems, `bootsnap` and `rdoc`, to versions without known vulnerabilities, so that CI's `security` job passes again. Only `Gemfile.lock` changed. The tests, rubocop, brakeman and bundler-audit pass locally, and the app was started and used with the new versions.

## 2. Timeline

1. **2026-12-25:** while pull request 76 (`names-with-symbols`) was being finalized, `bundler-audit` reported these two gems, and the `security` job then failed on that pull request.
2. **The owner:** "check run failed, check the issue and tell me what it is before fixing it". The cause was explained and this update proposed. It was first tried on a copy of the gem files outside the project.
3. **The owner:** "Separate branch". This branch was created from `master` and the gems updated.
4. **The owner:** "Finalize it". The checks were run again, this doc was written and the pull request opened.

## 3. Starting point

`bundle exec bundler-audit check --update` downloads the latest list of known vulnerabilities on every run. It passed on `master` on 2026-12-22 and failed on 2026-12-25 with the same `Gemfile.lock`: these advisories were added to the list on 2026-12-23. Pull request 76 changed no gem.

| Gem | Version | Advisory | Fixed in |
|---|---|---|---|
| `bootsnap` | 1.26.1 | GHSA-g89x-j74c-fw84 (medium) | 1.27.1 |
| `rdoc` | 8.1.0 | GHSA-f2h7-gh53-jh39 (medium) | 8.2.0 |
| `rdoc` | 8.1.0 | GHSA-r7hm-9qmr-qfh4 (medium) | 8.2.0 |

- `bootsnap` is in the `Gemfile` with no version. `config/boot.rb` loads it each time the app starts, to start faster.
- `rdoc` is not in the `Gemfile`. `irb`, the Ruby console, needs it.

**Risk to the app:**

- `bootsnap`: low. The problem needs another user account on the same machine that can write to the app's cache folder.
- `rdoc`: very low. Both problems are in its documentation servers (`rdoc --server`, `ri --server`), one of them only on Windows. A search of `app`, `config`, `lib` and `bin` found nothing that uses them.

## 4. Changes

```diff
-    bootsnap (1.26.1)
+    bootsnap (1.27.1)
-    rdoc (8.1.0)
+    rdoc (8.2.0)
```

Made with `bundle update bootsnap rdoc --conservative`.

What else is new in `bootsnap`, from its changelog: it now ignores cache files that do not belong to the current user, to root, or to the owner of the source file (this is the fix), and it finds the app's folder by itself. The app needs no change for either.

## 5. Decisions

- **A separate branch** (the owner's choice), not pull request 76, so that each branch holds one fix.
- **Only these two gems.** A full `bundle update` would have changed gems that have no known problem.
- **The advisories were not ignored** in bundler-audit's settings: fixed versions exist, and ignoring them would hide the problem.
- **The `Gemfile` is unchanged.** `bootsnap` has no version there, and the app does not use `rdoc` directly.

## 6. How it works now

The app behaves as before. After merging and pulling, run `bundle install` once to get the new versions, and restart the server if it was running.

## 7. Tests and verification

- `bin/rails test`: 247 runs, 3105 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 59 files, no offenses.
- `bundle exec brakeman`: 0 warnings, 0 errors.
- `bundle exec bundler-audit check --update`: no vulnerabilities found.

The tests do not cover how the app starts, so this was checked too, on a temporary copy of the development database (since deleted):

- `bin/rails server` starts;
- `bin/rails console` starts, with both new versions loaded;
- the app loads in full with `RAILS_ENV=production`;
- `bundle exec bootsnap precompile app/ lib/`, which the `Dockerfile` runs, finishes without an error;
- in Chrome at 390 px: signed in, logged a set, opened the split, Exercises, Equipment, History and the month, and switched to Portuguese. No page failed.

Not verified: the Docker image was not built, and the live site was not checked.

## 8. Every file changed

Two files.

- `Gemfile.lock`: the two versions.
- `doc/update-bootsnap-and-rdoc.md` (new): this doc.

No item in `Features.md` or `Issues.md` was moved, and no potential issue was added.

## 9. Known gaps

- The `security` job can fail again on any branch, with no change to the code, whenever a new vulnerability is published for a gem the app has.
- The `security` check of pull request 76 may stay red until `master`, with this update, is merged into it. Its own code is not the cause.
