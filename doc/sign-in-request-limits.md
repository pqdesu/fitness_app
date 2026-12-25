# Limits on sign-in, sign-up and password reset

## Summary

The app now limits how often one network address can try to sign in, create an account or ask for a password reset. Over a limit, the form comes back with "Too many tries. Wait a few minutes and try again.", in English or Portuguese. It uses Rails' own `rate_limit`: no new gem, no migration.

State: tested (256 tests pass) and tried in headless Chrome at phone width. Not tried on the live site or a real phone.

## Timeline

1. The owner asked for the next planned task: limits on sign-in, sign-up and password reset. The code was read to confirm that no limit existed.
2. The owner was asked about the numbers and chose the recommended ones (over looser per-address limits of 60 sign-ins and 20 sign-ups).
3. The plan was approved. The tests were written first and seen failing, then the limits were built and checked.
4. The owner asked to finalize the branch.

## Starting point

The app set no limit of its own on these three forms. Devise locks an account for 15 minutes after 10 wrong passwords, which counts per account, not per network address. Sign-in and password reset used Devise's controllers directly; only sign-up and the account page had the app's own controller (`Users::RegistrationsController`).

## Changes

### The limits

| Action | Limit | Counted by |
|---|---|---|
| Sign in (`POST /users/sign_in`) | 8 in 15 minutes | network address and email together |
| Sign in | 30 in 15 minutes | network address |
| Sign up (`POST /users`) | 10 in 1 hour | network address |
| Password reset request (`POST /users/password`) | 5 in 15 minutes | network address |

Every request counts, including a successful one. Showing a form is never limited, and neither is setting the new password from the reset link.

### `Users::SessionsController` (new)

Inherits Devise's and adds the two sign-in limits:

```ruby
rate_limit to: 8, within: 15.minutes, only: :create, prepend: true, name: "email",
           by: -> { address_and_email }, with: -> { too_many_tries }
rate_limit to: 30, within: 15.minutes, only: :create, prepend: true, name: "address",
           with: -> { too_many_tries }
```

- `prepend: true` is needed. `ApplicationController#switch_locale` calls `current_user`, and on a sign-in request that already checks the password. The limits have to run before it, so a refused try is not counted as a wrong password.
- Prepended limits run in reverse order, so the address limit, declared last, runs first. Once it is reached, no more per-email counters are created.
- Two limits in one controller need different `name:`s.
- `address_and_email` cleans the email as Devise does (strip, lower case), and copes with `user` or `user[email]` arriving as something other than text.

### `Users::PasswordsController` (new) and `Users::RegistrationsController`

One `rate_limit` each on `create`. `config/routes.rb` maps the two new controllers in `devise_for`. Devise's views are still found, because the new controllers inherit their view folders.

### `ApplicationController#too_many_tries`

Shared by the three controllers. It redirects to the controller's own `new` page (303) with the alert. It reads the language from the `locale` cookie itself, since the sign-in limits run before `switch_locale`. Rails' default answer would be an empty 429 page.

### Texts and documentation

`flash.application.too_many_tries` in `flash.en.yml` and `flash.pt-BR.yml`. The "Accounts" line in `CLAUDE.md` now describes the limits.

## Decisions

| Decision | Rejected | Why |
|---|---|---|
| Rails' `rate_limit` | A gem such as `rack-attack` | Built in, and enough here. |
| 8 for the address-and-email limit | A lower number | Successful sign-ins count too, and 8 stays below the 10 that lock an account. |
| 30 sign-ins and 10 sign-ups per address | 60 and 20 | Owner's choice. Both leave room for several people on one gym Wi-Fi. |
| Redirect with a message | The default empty 429 | The person can see what happened. |

Assumption: the live app runs one web dyno (checked 2026-12-23). The counts live in the Rails cache, which in production is files on the dyno.

## How it works now

Each request adds one to a counter in the cache; the counter expires after its window. Past the limit the request stops there: no password check, no new account, no email.

To try it in development, where the cache is off:

```bash
bin/rails dev:cache
```

Restart the server, type a wrong password 9 times, then run the same command again to switch the cache off.

In tests the cache stores nothing, so limits never trigger. `with_rate_limits` (in `test/test_helper.rb`) makes them count inside a block.

## Tests and verification

New tests in `test/integration/accounts_flow_test.rb`:

- the 9th sign-in try for one email is refused, also with capitals and spaces around it; `failed_attempts` stays at 8, the account is not locked, and the right password still works from another address
- the 31st sign-in try from one address is refused, whatever the email
- the 11th sign-up in an hour creates no user
- the 6th reset request sends no email, and the message is in Portuguese with that cookie
- a sign-in with `user=x` is not a server error

The first four failed before the change. The last one passed before and after: it guards the new key. No existing test was changed.

Results: `bin/rails test` 256 runs, 3162 assertions, 0 failures; `rubocop` no offenses; `brakeman` no warnings; `bundler-audit` no vulnerabilities.

In headless Chrome at 390 px, on a temporary copy of the database with the cache on: sign-up, sign-out, sign-in and a reset request worked as before, and the sign-in message showed on the 9th try, in English and Portuguese, with no sideways scroll.

Not verified: the live site, a real phone, and the sign-up and reset messages in a browser (covered by tests only).

## Every file changed

App:

- `app/controllers/application_controller.rb`: `too_many_tries`
- `app/controllers/users/sessions_controller.rb` (new): the two sign-in limits
- `app/controllers/users/passwords_controller.rb` (new): the reset limit
- `app/controllers/users/registrations_controller.rb`: the sign-up limit
- `config/routes.rb`: maps the new controllers
- `config/locales/flash.en.yml`: the message
- `config/locales/flash.pt-BR.yml`: the message

Tests:

- `test/integration/accounts_flow_test.rb`: the new tests
- `test/test_helper.rb`: `with_rate_limits`

Docs:

- `CLAUDE.md`: the "Accounts" line
- `doc/sign-in-request-limits.md` (new): this file

`doc/Features/Features.md` and `doc/Issues/Issues.md` had no item for this work, so neither changed.

## Known gaps

The counts are kept by each web server and start again on a restart. With more than one dyno, a shared cache store would be needed.
