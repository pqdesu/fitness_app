# Security audit

## 1. Summary

A full security audit of the app was run on 2026-12-22, on commit `df8f243`, with Cloudflare's `security-audit` skill. This branch only records that it was done and how. It changes no code, no test, no configuration and no gem.

This repository is public, so **this doc does not say what the audit found**. The findings, with their causes and fixes, are in a report on the owner's machine, outside the repository:

```
~/security-audit-skill/fitness_app/run-1/FINAL-REPORT.md
```

## 2. Timeline

1. **"Install this skill and run the security audit for my app"**, with the address of `cloudflare/security-audit-skill`. The skill was installed for the owner's user (`~/.claude/skills/security-audit`), replacing an older copy, which was kept in `~/security-audit-skill/previous-skill-copy`.
2. The owner was asked how deep to go and chose the **full audit**.
3. The owner was asked how to check the gems and chose to **send their names and versions to osv.dev**, a public database of known vulnerabilities. Nothing else was sent there.
4. The audit ran, the main findings were reproduced, and the results were given to the owner in the session.
5. **"finalize this branch"**: this doc and the pull request.

## 3. Starting point

- `brakeman` and `bundler-audit` already ran on every push and reported nothing. They look for known code patterns and known gem vulnerabilities; they do not judge the app's own rules, such as who may change what.
- `doc/new-version-review.md` and `doc/app-status-review.md` had reviewed parts of the app's security by hand.
- No review had covered the whole app at once.

## 4. Changes

Only this file is added. The work was the audit itself:

| Step | What it did |
|---|---|
| Unit review | The code was split into 25 parts, each read by its own reviewer |
| Second check | A different reviewer tried to disprove each finding |
| Cross-unit pass | Looked for problems between the parts |
| History | Read past security fixes, looking for the same mistake elsewhere |
| Variant search | Looked for repeats of the more serious findings |
| Chain step | Looked for small weaknesses that combine into a bigger one |
| Dependency check | Compared 112 gems and packages with osv.dev: no known vulnerabilities |
| Reproduction | The main findings were tried for real, on the test database |

The reviewers were 40 Claude agents (Opus 5.6, medium effort). They could only read and search files: no commands, no writing and no network. This was tested before the audit started.

## 5. Decisions

- **The findings stay out of the repository** until they are fixed. Rejected: listing them here or in `Issues.md`, which would show anyone how to use them against the live app.
- **`doc/Issues/Issues.md` was not changed**, for the same reason. The finalize routine normally records known risks under "Potential issues"; here they are only in the private report.
- **No fix is on this branch.** The owner asked for an audit, and each fix gets its own branch.
- **The app's own agents were used** instead of the skill's launcher, because the launcher needs the `claude` command line tool to be signed in and it was not.
- **The reproduction tests are not in `test/`.** They show the weaknesses, so they are kept beside the report, in `repro/`. Each fix should add its own normal test.

## 6. How it works now

The app behaves exactly as before.

To fix a finding: read it in the report, check that the code it names has not changed since, fix it on a branch of its own with a test, and describe it in that branch's doc.

To run the reproduction tests from the project folder (they use the test database and undo what they write):

```bash
bin/rails test ~/security-audit-skill/fitness_app/run-1/repro/audit_repro_test.rb
```

They print `REPRODUCED` or `NOT REPRODUCED` for each finding and contain no assertions, so read the lines, not the final count.

## 7. Tests and verification

- `bin/rails test`: 247 runs, 3105 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 59 files, no offenses.
- `bundle exec brakeman`: 0 warnings, 0 errors.
- `bundle exec bundler-audit check`: no vulnerabilities found.
- Not done: a check in a browser, because no page, style or script changed.

## 8. Every file changed

One file.

- `doc/security-audit.md`: this doc.

No item in `Features.md` or `Issues.md` was moved, and no potential issue was added (see Decisions).

## 9. Known gaps

- The findings are not fixed by this branch.
- The report exists only on the owner's machine. It is lost if that folder is deleted.
- Not covered: the live site's settings and data, and known vulnerabilities in the JavaScript files copied into the app or shipped inside gems.
- Not run: the skill's separate passes for sessions and tokens and for entry points, and a second full review.
- The report's title says "INCOMPLETE" because 8 findings cite files outside the repository. Those files were checked: they are inside the installed gems.
- The audit was made by AI models, and so was its second check. It does not replace a review by a person.
