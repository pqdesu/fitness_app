# update-vulnerable-gems-and-node

## Summary

CI's `security` job started failing on `master` after PR #49 was merged. The code hadn't changed: `bundler-audit` downloads the latest advisory database on every run, and that database had new advisories for two gems the lockfile held at old versions. This branch updates them to their latest releases:

- `rack` 3.2.8 → **3.2.9**
- `websocket-driver` 0.9.0 → **0.9.2**

It also moves every CI job from `actions/checkout@v4`, which runs on the deprecated Node 20, to **`actions/checkout@v7`**, which runs on Node 24. That clears the deprecation warning GitHub printed on each job.

State: locally `bin/rails test` passes (216 runs, 2838 assertions, 0 failures, 0 errors), `bundle exec rubocop` reports no offenses, `bundle exec brakeman` reports 0 warnings, and `bundle exec bundler-audit check --update` finds no vulnerabilities. The checkout v7 change can only run on GitHub, so it is verified by this branch's first CI run.

## Timeline

1. **"Check the latest run failed about security on github. Investigate and tell me what went wrong. Do not change any files."** Listed the recent runs with `gh run list`. The failed one is run 47989890504 (push to `master`, "Merge pull request #49 from pqdesu/smooth-page-changes", 2026-12-08). In its `security` job, brakeman passed and `bundle exec bundler-audit check --update` exited 1. Read the failing log (`gh run view --log-failed`), found where each gem comes from in `Gemfile.lock`, and checked rubygems for the fixed versions. Reported it; changed nothing.
2. **"Yes please update the gems and get the latest version. Also update Node as well. First update locally and test it. For that please create a new branch and name it according to the task."** Created the worktree `.claude/worktrees/update-vulnerable-gems-and-node` on the new branch `update-vulnerable-gems-and-node` from `master`. Ran `bundle update --conservative rack websocket-driver`. Looked up the latest `actions/checkout` release (v7.0.1) and the Node runtime it declares (`node24`), confirmed `ruby/setup-ruby@v1` already declares `node24`, and changed the three `actions/checkout@v4` lines to `@v7`. Ran the tests, rubocop, brakeman and bundler-audit (all clean), then committed.
3. **"what is this v7 checkout?"** Explained what the action does and read the v5, v6 and v7 release notes to check nothing in them affects this workflow (see Decisions).
4. **"finalize the branch"** Ran this skill.

## Starting point

- `.github/workflows/ci.yml` has three jobs (`test`, `lint`, `security`), each starting with `actions/checkout@v4` and `ruby/setup-ruby@v1`. `security` runs `bundle exec brakeman --no-pager` and then `bundle exec bundler-audit check --update`.
- The last green run on `master` was 46894462553 (2026-12-02). The advisory database the failing run downloaded was last updated 2026-12-07 11:44 +0100 (commit `682e784`, 1431 advisories). `Gemfile.lock` last changed on 2026-12-01.
- bundler-audit reported six advisories:

| Gem (locked) | Advisory | Criticality | Fixed in |
|---|---|---|---|
| rack 3.2.8 | CVE-2026-142590 / GHSA-frgv-948x-h96g: `Rack::Multipart::Parser` keeps CRLF from multipart part headers in parsed parameter names (incomplete fix for CVE-2026-26962) | Medium | >= 3.2.9 |
| rack 3.2.8 | CVE-2026-142594 / GHSA-r243-pfwh-7rpx: `Rack::Multipart` finds the boundary by substring match rather than parameter parsing (parser differentials, WAF bypass) | Low | >= 3.2.9 |
| rack 3.2.8 | GHSA-58mf-c3jj-277p: CPU exhaustion in the multipart parser | High | >= 3.2.9 |
| websocket-driver 0.9.0 | CVE-2026-140015 / GHSA-7c6x-34q5-4g2j: memory exhaustion after a WebSocket close | High | >= 0.9.1 |
| websocket-driver 0.9.0 | CVE-2026-144293 / GHSA-q3c8-h5pg-2836: excessive memory use from draft-75/76 buffering | High | >= 0.9.2 |
| websocket-driver 0.9.0 | CVE-2026-144294 / GHSA-xr87-hm5c-qpwp: memory exhaustion when a client ignores the Close frame | High | >= 0.9.2 |

- Neither gem is in the `Gemfile`. `rack` is required by Rails (actionpack, railties, rack-session, rack-test, rackup, puma's stack). `websocket-driver` is required by `actioncable (8.1.4.1)` as `websocket-driver (>= 0.6.1)`.
- Every job also printed: "Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/checkout@v4." The app itself uses no Node (importmap); this is the runtime GitHub uses to run the action.

## Changes

### 1. `Gemfile.lock`: rack and websocket-driver at their latest releases

Before:

```
    rack (3.2.8)
    ...
    websocket-driver (0.9.0)
```

After:

```
    rack (3.2.9)
    ...
    websocket-driver (0.9.2)
```

Made with `bundle update --conservative rack websocket-driver`. The diff is these two lines only; no other gem moved. Both are the newest releases on rubygems (`gem search -r` showed `rack (3.2.9)` and `websocket-driver (0.9.2)`), and both satisfy every advisory above.

Reason: clears all six advisories, so `bundler-audit check` passes again.

### 2. `.github/workflows/ci.yml`: `actions/checkout@v4` → `@v7`

Before, in each of `test`, `lint` and `security`:

```yaml
      - uses: actions/checkout@v4
```

After:

```yaml
      - uses: actions/checkout@v7
```

Reason: v4 targets Node 20, which GitHub has deprecated and already forces onto Node 24 with a warning. v7's `action.yml` declares `using: node24`. `ruby/setup-ruby@v1` already declares `using: 'node24'`, so it stays as it is.

## Decisions

- **`--conservative` instead of a plain `bundle update`.** A plain update of the two gems could also move their dependencies (`base64`, `websocket-extensions`, rack's dependents). `--conservative` moves only the named gems. Their newest versions fit the existing constraints, so nothing else had to move. Rejected: `bundle update` of the whole bundle, which would mix unrelated upgrades into a security fix.
- **No version pins added to the `Gemfile`.** The lockfile is what CI installs, and pinning transitive gems in the `Gemfile` would make later Rails updates harder. Rejected: `gem "rack", ">= 3.2.9"`.
- **checkout v7 rather than v5.** v5 is the first version on Node 24 and would have cleared the warning. The owner asked for the latest, so v7 it is. Release notes checked for breaking changes:
  - v5 (2025-08-11): Node 24; needs runner v2.327.1 or newer (GitHub-hosted `ubuntu-latest` runners are kept current).
  - v6 (2025-11-20): saves the git credentials to a separate file instead of the repo's git config.
  - v7 (2026-06-18): refuses to check out a fork's pull request in `pull_request_target` and `workflow_run` workflows; the rest is dependency updates and an ESM rewrite.
  This workflow uses only `push` and `pull_request`, passes no `with:` options to checkout, and never runs git commands that depend on the stored credentials, so none of these changes apply. Assumption, until the first CI run confirms it.
- **The major tag `@v7` rather than an exact `@v7.0.1` or a commit SHA.** This matches how the workflow already referenced `@v4` and `@v1`, and picks up v7 patch releases. Pinning to a SHA would be stricter supply-chain hygiene; not asked for.
- **`ruby/setup-ruby` left at `@v1`.** It is already on Node 24, and v1 is its only major line.

## How it works now

Nothing in the app's behaviour changes. Rails loads rack 3.2.9 and, through Action Cable, websocket-driver 0.9.2. CI checks out the code with `actions/checkout@v7` on Node 24 and then runs the same steps as before.

To try it locally from the branch:

```bash
bundle install
bin/rails test
bundle exec bundler-audit check --update
```

## Tests and verification

Run in the worktree on 2026-12-08:

- `bin/rails test`: 216 runs, 2838 assertions, 0 failures, 0 errors, 0 skips (run twice: after the change, and again while finalizing).
- `bundle exec rubocop`: 58 files inspected, no offenses detected.
- `bundle exec brakeman --no-pager -q`: Security Warnings: 0.
- `bundle exec bundler-audit check --update`: No vulnerabilities found (advisory database commit `682e784`).

Not verified:

- `actions/checkout@v7` on GitHub: it only runs once the branch is pushed. Check that all three jobs are green and the Node 20 warning is gone.
- No server was run and no page was opened in a browser; no view, style or script changed.
- Not deployed to Heroku.

## Every file changed

Build and CI (2):

- `Gemfile.lock`: rack 3.2.8 → 3.2.9 and websocket-driver 0.9.0 → 0.9.2.
- `.github/workflows/ci.yml`: the three `actions/checkout@v4` lines → `@v7`.

Docs (1):

- `doc/update-vulnerable-gems-and-node.md`: this change doc.

`doc/Features/Features.md` and `doc/Issues/Issues.md` are unchanged: neither lists this failure as a feature or an issue, so there was nothing to move, and no potential issue was added.

## Known gaps

- The first CI run on this branch is the real test of checkout v7. If a job fails at checkout, `@v5` (the smallest version on Node 24) is the fallback.
- New advisories can fail `bundler-audit` again at any time without any code change, because CI downloads the latest database on every run. This branch fixes today's six only.
