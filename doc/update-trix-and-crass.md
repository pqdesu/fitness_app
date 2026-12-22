# Update trix and crass

## 1. Summary

Updates two gems that come with Rails, `action_text-trix` and `crass`, to versions without known vulnerabilities, so that CI's `security` job passes again. Only `Gemfile.lock` changed. The tests, rubocop, brakeman and bundler-audit pass locally.

## 2. Timeline

1. **2026-12-22, the owner:** "2 checks did not pass. First investigate the reason and what it is and then propose a fix", about pull request 73 (`branches-not-worktrees`). Both failed checks were the `security` job, run once for the push and once for the pull request. The cause was explained and this update proposed, without changing anything.
2. **The owner:** "Separate branch". This branch was created from `master` and the gems updated.
3. **The owner:** "Finalize it". This doc was written and the pull request opened.

## 3. Starting point

`bundle exec bundler-audit check --update` downloads the latest list of known vulnerabilities on every run. It passed on `master` on 2026-12-13 and failed on 2026-12-22 with the same `Gemfile.lock`, so the advisories were most likely added in between. Pull request 73 changed no gem.

| Gem | Version | Advisories |
|---|---|---|
| `action_text-trix` | 2.1.19 | GHSA-gvfx-pgvh-w672 (high); GHSA-3p5x-v65h-jx8c, GHSA-9r93-g3mq-3hqw, GHSA-jx3j-h6w8-gwh2, GHSA-pwv5-32x7-7276 (medium); GHSA-9hhj-54w9-5589 (unrated) |
| `crass` | 1.0.8 | GHSA-cpc4-vxpc-8mf7, GHSA-r354-rvfx-wqvc (unrated) |

Neither gem is in the `Gemfile`: `actiontext` (part of Rails) needs the first, and `loofah` needs the second.

**Risk to the app:** probably very low. `config/application.rb` does not load Action Text, and a search of `app`, `config` and `lib` found no rich text and no call that cleans up HTML.

## 4. Changes

```diff
-    action_text-trix (2.1.19)
+    action_text-trix (2.1.21)
-    crass (1.0.8)
+    crass (1.0.10)
```

Made with `bundle update action_text-trix crass --conservative`. The advisories ask for at least 2.1.20 and 1.0.10.

## 5. Decisions

- **A separate branch** (the owner's choice), not pull request 73, so that each branch holds one fix.
- **Only these two gems.** A full `bundle update` would have changed gems that have no known problem.
- **The advisories were not ignored** in bundler-audit's settings: fixed versions exist, and ignoring them would hide the problem.
- **The `Gemfile` is unchanged.** The app does not use these gems directly, so they do not belong there.

## 6. How it works now

The app behaves as before. After merging and pulling, run `bundle install` once to get the new versions.

## 7. Tests and verification

- `bin/rails test`: 247 runs, 3105 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 59 files, no offenses.
- `bundle exec brakeman`: 0 warnings, 0 errors.
- `bundle exec bundler-audit check --update`: no vulnerabilities found.
- Not done: a check in a browser, because no page, style or script changed.

## 8. Every file changed

Two files.

- `Gemfile.lock`: the two versions.
- `doc/update-trix-and-crass.md`: this doc.

No item in `Features.md` or `Issues.md` was moved, and no potential issue was added.

## 9. Known gaps

- The `security` job can fail again on any branch, with no change to the code, whenever a new vulnerability is published for a gem the app has.
- Pull request 73 keeps failing its `security` check until `master`, with this update, is merged into it.
