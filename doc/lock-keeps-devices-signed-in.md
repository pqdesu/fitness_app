# A locked account keeps its devices signed in

## Summary

Devise locks an account for 15 minutes after 10 wrong passwords. That lock now stops only new sign-ins with a password. A device that is already signed in, or has the "remember me" cookie, keeps working. Two small methods in `User`; no migration, no new text, no change to a page.

State: tested (259 tests pass) and tried in headless Chrome at phone width. Not tried on the live site or a real phone.

## Timeline

1. The owner asked for the next planned task: what a lock does to devices that are already signed in. The code and Devise's source were read to confirm the behaviour.
2. The owner was asked about the lock's numbers and chose to keep them: 10 wrong passwords, 15 minutes.
3. The plan was approved. The tests were written first and seen failing, then the methods were added one at a time and checked.
4. The owner asked to finalize the branch.

## Starting point

`User` uses Devise's `:lockable`. Devise asks two questions about an account:

- `active_for_authentication?`, on every request, also for a session that is already open;
- `valid_for_authentication?`, when a sign-in is checked, by password or by the "remember me" cookie.

`:lockable` answers no to both while the account is locked, so the lock applied to devices already in use as well.

## Changes

### `app/models/user.rb`

```ruby
def active_for_authentication? = super || access_locked?

def valid_for_authentication?(&) = block_given? ? super : true
```

- **`active_for_authentication?`**: a lock no longer makes the account inactive, so an open session continues.
- **`valid_for_authentication?`**: Devise passes a block when there is a password to check, and none for the "remember me" cookie. With a block, Devise's own check runs as before: it counts wrong passwords and refuses a locked account. Without one the answer is yes.

Both are needed. With only the first, the test for a device that has just the "remember me" cookie still fails.

### `CLAUDE.md`

The "Accounts" line says what a lock stops and which two methods decide it.

## Decisions

| Decision | Rejected | Why |
|---|---|---|
| Keep 10 wrong passwords and 15 minutes | A 5 minute lock, or 20 tries | Owner's choice. Password guessing stays slow. |
| Override the two methods in `User` | Removing `:lockable` | The lock still protects sign-in with a password. |
| Let the "remember me" cookie in during a lock | Open sessions only | A phone that closed the browser often has only that cookie left. |

## How it works now

While an account is locked:

| Situation | Result |
|---|---|
| A device that is signed in | Keeps working |
| A device with only the "remember me" cookie | Keeps working |
| A new sign-in, even with the right password | Refused, with the usual "Invalid email or password." |
| A password reset from the email's link | Signs in at once |

The lock ends by itself after 15 minutes. A device that signs out during a lock, or closed the browser without "Remember me", waits for that like any new sign-in.

If another Devise module that can block an account is added later, review `active_for_authentication?`: while the account is locked it answers yes, whatever the other module says.

To try it: sign in on one browser, type a wrong password for the same email ten times in a private window, then keep using the first browser.

## Tests and verification

New tests in `test/integration/accounts_flow_test.rb`, each with the account locked from another session:

- a device that is signed in still opens pages
- a device with only the "remember me" cookie (its session cookie deleted) still opens pages, and the account stays locked
- a password reset from the email's link signs in

All three failed before the change, with a redirect to the sign-in page. The existing test "an account is locked after ten wrong passwords" passes unchanged: a new sign-in with the right password is refused, and works again after 16 minutes.

Results: `bin/rails test` 259 runs, 3169 assertions, 0 failures; `rubocop` no offenses; `brakeman` no warnings; `bundler-audit` no vulnerabilities.

In headless Chrome at 390 px, on a temporary copy of the database, with the account locked from elsewhere: a set was added, Home opened, and the Splits page opened with only the "remember me" cookie left, in English and Portuguese. A new browser with the right password was refused, in both languages.

Not verified: the live site, a real phone, and the password reset in a browser (covered by a test only).

## Every file changed

App:

- `app/models/user.rb`: the two methods

Tests:

- `test/integration/accounts_flow_test.rb`: the three tests and their `lock_from_elsewhere` helper

Docs:

- `CLAUDE.md`: the "Accounts" line
- `doc/lock-keeps-devices-signed-in.md` (new): this file

`doc/Features/Features.md` and `doc/Issues/Issues.md` had no item for this work, so neither changed.

## Known gaps

None in what this branch set out to do. The lock ends by time only; there is no other way to end it early.
