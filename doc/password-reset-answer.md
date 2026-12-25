# One answer to every password reset request

## Summary

In production, asking for a password reset now always goes back to the sign-in page with the usual message, also when the email cannot be sent. It is one setting in `config/environments/production.rb`. No migration, no new text, no change to a page.

State: tested (260 tests pass) and tried in headless Chrome at phone width with the production settings. Not tried on the live site or a real phone.

## Timeline

1. The owner asked for the next planned task: what the password reset page answers. The app was run with its production settings, in a separate copy with a temporary database, to see what happens today.
2. The owner was asked whether to hide the "Forgot your password?" link until the app can send mail, and chose to keep it.
3. The plan was approved. The test was written first and seen failing, then the setting was added and checked.
4. The owner asked to finalize the branch.

## Starting point

Production has no mail server set up. Rails raises an error when an email cannot be sent, unless it is told not to, so a reset request could end in an error page. Development already ignored such errors.

## Changes

### `config/environments/production.rb`

Rails' commented-out default became a real setting:

```ruby
# No mail server is set up yet, so an email that cannot be sent is ignored instead of showing an
# error page. Look at this again when mail is set up.
config.action_mailer.raise_delivery_errors = false
```

### `CLAUDE.md`

The `MAILER_SENDER` line says that production has no mail server yet and that an email that cannot be sent is ignored there.

## Decisions

| Decision | Rejected | Why |
|---|---|---|
| Ignore delivery errors (`raise_delivery_errors`) | Turning sending off (`perform_deliveries = false`) | Mail starts working as soon as a server is set up, with nothing else to switch on. |
| A setting | Catching the error in the controller | One line, and the same one development uses. |
| Keep the "Forgot your password?" link | Hiding it until mail works | Owner's choice. |

## How it works now

A reset request goes back to the sign-in page with "If your email address exists in our database, you will receive a password recovery link at your email address in a few minutes.", in English or Portuguese. The limit of 5 requests in 15 minutes is unchanged.

The setting applies to every email the app sends in production, not only this one.

Development looks the same as before. To see the change, use "Forgot your password?" on the live site after the deploy.

## Tests and verification

New test in `test/integration/accounts_flow_test.rb`: with a mail server that refuses the connection, a request for an email with an account and one without get the same status, page and message. It reads the setting from `production.rb`, so it failed before the change (connection refused) and fails again if the line is removed. It puts the mail settings back afterwards. No existing test was changed.

Results: `bin/rails test` 260 runs, 3171 assertions, 0 failures; `rubocop` no offenses; `brakeman` no warnings; `bundler-audit` no vulnerabilities.

In headless Chrome at 390 px, against a separate copy of the app running with the production settings and a temporary database: the link on the sign-in page, the form and the message, with both kinds of email, in English and Portuguese. That copy had `force_ssl` off, because it ran without a certificate.

Not verified: the live site and a real phone.

## Every file changed

App:

- `config/environments/production.rb`: the setting

Tests:

- `test/integration/accounts_flow_test.rb`: the new test

Docs:

- `CLAUDE.md`: the `MAILER_SENDER` line
- `doc/password-reset-answer.md` (new): this file

`doc/Features/Features.md` and `doc/Issues/Issues.md` had no item for this work, so neither changed.

## Known gaps

- No reset email arrives until a mail server is set up, although the message mentions one.
- While errors are ignored, a failed email shows no error anywhere. Review the setting when mail is set up.
