# The seed makes an admin only of an account it creates

## Summary

`bin/rails db:seed` now gives admin rights only to an account it creates itself. If the admin's email already has an account that is not an admin, the seed stops with a clear error and changes nothing. In production it needs both `ADMIN_EMAIL` and `ADMIN_PASSWORD`. No migration and no change to a page.

State: tested (263 tests pass), and the real commands were tried on a temporary database. Not run on the live site.

## Timeline

1. The owner asked for the next planned task: which account the seed makes an admin. The code was read and today's behaviour confirmed on the test database.
2. The plan was approved. The tests were written first and seen failing, then `db/seeds.rb` was changed and checked.
3. The owner asked to finalize the branch.

## Starting point

The seed looked the admin up by email, set the password only on a new account, and marked the account as an admin in every case. In production it required `ADMIN_PASSWORD`, but not `ADMIN_EMAIL`, which fell back to the development default.

Heroku deploys do not run `db:seed`; the release step runs `db:migrate` and `seed:standard`.

## Changes

### `db/seeds.rb`

```ruby
admin_email, admin_password = { "ADMIN_EMAIL" => "admin@example.com", "ADMIN_PASSWORD" => "admin123456" }.map do |name, default|
  ENV.fetch(name) { Rails.env.production? ? raise("Set #{name} to seed the admin user") : default }
end

# Only an account created here becomes an admin: one that already has this email may be someone else's.
admin = User.find_for_authentication(email: admin_email) ||
        User.create!(email: admin_email, password: admin_password, admin: true)
unless admin.admin?
  raise "#{admin.email} already has an account that is not an admin, and it was not changed. ..."
end
```

- Both variables follow one rule: a default in development, required in production.
- `User.find_for_authentication` is Devise's own lookup. It cleans the email the way it is saved, so capitals or spaces around it still find the account.
- The error says how to make the account an admin on purpose: from the Users page, or with the console command it prints.

### Documentation

`README.md`, `doc/Prompt/project-context.md` and `CLAUDE.md` say what the seed does with an existing account and what production needs.

## Decisions

| Decision | Rejected | Why |
|---|---|---|
| Stop with an error | Skip the account and carry on | The person running the seed expects an admin at the end, so they should see that there is none. |
| Leave an existing admin as it is | Set its password from `ADMIN_PASSWORD` | Running the seed again must change nothing. |
| Require `ADMIN_EMAIL` in production | Keep the default | The default is for development only. |

## How it works now

| The admin's email | What the seed does |
|---|---|
| Has no account | Creates it as an admin, with `ADMIN_PASSWORD` |
| Is already an admin | Changes nothing |
| Has an account that is not an admin | Stops before loading anything else, and changes nothing |

In development nothing has to be set: `bin/setup` and `bin/rails db:seed` still create `admin@example.com`. If that account's admin mark was removed by hand, the seed now stops instead of giving it back.

To try it, run `bin/rails db:seed` twice: the second run prints the same admin and adds nothing.

## Tests and verification

New file `test/lib/seeds_test.rb`, which loads `db/seeds.rb`:

- the seed creates the admin with the given password, and a second run changes nothing, also with capitals and spaces in the email and another password
- an account that already has the admin's email: the seed stops, and nothing about the account changes
- in production without `ADMIN_EMAIL`, or without `ADMIN_PASSWORD`, the seed stops and creates nobody

All three failed before the change. No existing test was changed.

Results: `bin/rails test` 263 runs, 3188 assertions, 0 failures; `rubocop` no offenses (the project's settings leave out `db/` and `test/`); `brakeman` no warnings. `bundler-audit` reports newer versions of `debug`, `msgpack`, `nokogiri` and `puma`. This branch does not touch the gems; they are updated on a branch of their own.

The real commands, on a temporary database in a separate copy of the app:

- `db:prepare` on a new database with no variables: 3 users, 47 exercises and 145 sets, with `admin@example.com` as the only admin; `db:seed` again gave the same numbers
- `db:seed` with that account no longer an admin: the error, and the account unchanged
- with the production settings, only `ADMIN_PASSWORD`: "Set ADMIN_EMAIL to seed the admin user"; with both: the admin was created

Not verified: the live site. No browser check, because no page changed.

## Every file changed

App:

- `db/seeds.rb`: the admin account

Tests:

- `test/lib/seeds_test.rb` (new): the three tests

Docs:

- `README.md`: the seed paragraph
- `doc/Prompt/project-context.md`: the seed paragraph
- `CLAUDE.md`: a paragraph under the commands
- `doc/seed-admin-account.md` (new): this file

`doc/Features/Features.md` and `doc/Issues/Issues.md` had no item for this work, so neither changed.

## Known gaps

None in what this branch set out to do.
