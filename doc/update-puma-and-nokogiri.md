# Update puma, nokogiri, msgpack and debug

## Summary

Updates four gems to fix releases without known vulnerabilities, so that CI's `security` job passes again. Only `Gemfile.lock` changed. The tests, rubocop, brakeman and bundler-audit pass locally, and the app was started and used with the new versions.

## Timeline

1. **2027-01-01:** while pull request 82 (`seed-admin-account`) was being checked, `bundler-audit` reported these four gems. The `security` job then failed on that pull request.
2. **The owner:** "Update the gems". The update was previewed outside the project, the release notes were read, and the plan was approved. This branch was created from `master` and the gems updated.
3. **The owner:** "Finalize it". The checks were run again, this doc was written and the pull request opened.

## Starting point

`bundle exec bundler-audit check --update` downloads the latest list of known vulnerabilities on every run. CI passed on `master` on 2026-12-25 and the same `Gemfile.lock` failed on 2027-01-01, because the list had grown.

| Gem | Version | Advisories | Fixed in |
|---|---|---|---|
| `puma` | 8.1.2 | GHSA-7q89-p6pc-544r, GHSA-9v95-fm6g-2gj5, GHSA-r3wq-wqc8-m4pv, GHSA-rhp6-mwcq-4p4c, GHSA-w67v-xw8r-x55m | 8.1.3 |
| `nokogiri` | 1.19.7 | GHSA-gqcm-cgjr-rj43, GHSA-6hw9-9f4r-6qjx, GHSA-m2m9-x8hc-cr69 | 1.19.8 |
| `msgpack` | 1.8.7 | GHSA-2h8x-wf8h-5gp6, GHSA-9jqc-mfr7-47f3, GHSA-vqmj-5m9p-qq9h | 1.8.8 |
| `debug` | 1.11.1 | GHSA-7r39-x8rp-x2hf, GHSA-wg5r-4h8f-3w25 | 1.11.2 |

Where each one is used:

- `puma` is the web server, in development and on the live site. It is the one that matters most here.
- `nokogiri` comes with Rails. A search of `app`, `lib` and `config` found no direct use of it. Two of its three advisories are only for JRuby, which this app does not use.
- `msgpack` comes with `bootsnap`. Its three advisories are only for JRuby.
- `debug` is in the `Gemfile` for development and tests, so it is not on the live site.

## Changes

```diff
-    debug (1.11.1)
+    debug (1.11.2)
-    msgpack (1.8.7)
+    msgpack (1.8.8)
-    nokogiri (1.19.7-<platform>)
+    nokogiri (1.19.8-<platform>)
-    puma (8.1.2)
+    puma (8.1.5)
```

`nokogiri` has one line for each of its eight platforms, so the diff is 11 lines.

Made with `bundle update puma nokogiri msgpack debug --conservative --patch --strict`.

What else comes with them, from the release notes:

- `puma` 8.1.4 is bug fixes: among them, it refuses a request that has both `Content-Length` and `Transfer-Encoding`. `puma` 8.1.5 has two more security fixes, for reading requests, which `bundler-audit` did not list.
- `debug` 1.11.2 refuses connections from VS Code and Chrome DevTools when a debugger cookie is set (`RUBY_DEBUG_COOKIE`). Without that variable nothing changes.

The app needs no change for any of these.

## Decisions

| Decision | Rejected | Why |
|---|---|---|
| Fix releases only (`--patch --strict`) | The newest versions: `puma` 8.2.1, `nokogiri` 1.20.0, `debug` 1.13.3 | Those add features and stricter rules, and `nokogiri` 1.20.0 was a few days old. The fix releases already clear every advisory. |
| Only these four gems | A full `bundle update` | It would change gems that have no known problem. |
| A branch of its own | Adding it to pull request 82 | One fix per branch. |
| Update | Ignoring the advisories that are only for JRuby | Fixed versions exist, and an ignore list would have to be looked after. |

The `Gemfile` is unchanged: `puma` is `>= 5.0` there, `debug` has no version, and the other two come with other gems.

## How it works now

The app behaves as before. After merging and pulling, run `bundle install` once to get the new versions, and restart the server if it was running.

## Tests and verification

- `bin/rails test`: 260 runs, 3171 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 62 files, no offenses.
- `bundle exec brakeman`: 0 warnings.
- `bundle exec bundler-audit check --update`: no vulnerabilities found.

No test was added or changed: the existing tests and `bundler-audit` cover this.

The tests do not cover how the app starts, so this was checked too, in a separate copy of the app on a temporary copy of the development database (both since deleted):

- the server starts on `puma` 8.1.5 in development and with the production settings, and answers the sign-in page in both (the redirect to HTTPS was turned off in the copy, to open it locally);
- `bin/rails console` starts, with all four new versions loaded;
- `bundle exec bootsnap precompile app/ lib/`, which the `Dockerfile` runs, finishes without an error;
- in Chrome at 390 px, with the production settings: signed in, logged a set, opened Home, the split, Exercises, Equipment, History and the month, and switched to Portuguese. No page failed and there were no JavaScript errors.

Not verified: the Docker image was not built, and the live site was not checked.

## Every file changed

Two files.

- `Gemfile.lock`: the four versions.
- `doc/update-puma-and-nokogiri.md` (new): this doc.

`doc/Features/Features.md` and `doc/Issues/Issues.md` had no item for this work, so neither changed.

## Known gaps

- The `security` job can fail again on any branch, with no change to the code, whenever a new vulnerability is published for a gem the app has.
- The `security` check of pull request 82 stays red until this update is merged and that branch is updated from `master`. Its own code is not the cause.
