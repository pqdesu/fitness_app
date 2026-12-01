# heroku-deploy-setup

## 1. Summary

This branch gives the app the two files Heroku reads from a repository, and removes the rule that the seed data is dumped before every commit.

- **`Procfile`** (new): starts the web server with Puma and adds a release phase. `bin/rails db:migrate` runs before every deploy goes live, so a new migration reaches the staging database on its own.
- **`app.json`** (new): gives every Heroku CI test run its own Postgres 18 database inside the test dyno (`heroku-postgresql:in-dyno`). Until now Heroku CI had no database and failed before running a single test.
- **Seed data rule removed** (owner, 2026-12-01: "I will not need it anymore. If test data is needed I will create a general seed file later"). The rule is gone from `CLAUDE.md`, the step is gone from the `finalize-branch` skill, and the `update-seed-data` skill is deleted.

State: `bin/rails test` passes (204 runs, 0 failures) and rubocop reports no offenses. No app code changed. Heroku CI passed on this branch (run 11, 204 runs, 0 failures), its first green run. The release phase has not run yet: it runs on the first deploy after the merge.

## 2. Timeline

1. **"Investigate a deployment problem"** (read only). Two problems: the staging app returned 500 on `/users/sign_up`, and Heroku CI failed on every run with `Connection refused` on 127.0.0.1:5432. I read the repository's deploy, database and CI files and Heroku's own documentation. Neither problem was in the code. The repository had no `Procfile` (so nothing ran migrations on deploy) and no `app.json` (so Heroku CI had no database).
2. **"Let's go from steps."** Step 1, installing the Heroku CLI and logging in, needed the owner's `sudo` password and browser. The owner did it.
3. **"Done, logged in."** Read-only Heroku commands:
   - The pipeline `fitnessapp-pipeline` has one app, `fitnessapp` (staging), on heroku-24 with the classic `heroku/ruby` buildpack. Its web process was Heroku's default, `bin/rails server -p ${PORT:-5000} -e $RAILS_ENV`.
   - The database (Essential-0, Postgres 18.4) already had all 31 migrations (`schema_migrations` newest `20261130153313`) and 1 user. `/users/sign_up` returned 200. Someone had created the tables by hand after the logs were taken, so problem 1 was already gone but would come back with the next migration.
   - Releases: v3 deployed `77b40a5` (28 Nov), the code whose `application_controller.rb:18` was in the 500's log; v5 deployed `f847f13`, today's `master`. Staging is up to date, and deploys happen even when Heroku CI fails.
   - All 10 Heroku CI runs had "errored". The pipeline has no CI config vars, so the 127.0.0.1 comes from Heroku, not from a setting.
4. **"Keep, add app.json."** The owner kept Heroku CI. I created this worktree and branch, wrote `Procfile` and `app.json`, and checked them locally (section 7).
5. **"Before finalizing please remove the update seed data instruction… After removing that instruction, finalize it."** I removed the rule from `CLAUDE.md`, step 3b and its file permission from `finalize-branch`, and deleted the `update-seed-data` skill. Then I finalized without the seed step.

## 3. Starting point

**Staging returned 500 on sign-up.** The logs showed, in order:

1. `connection to server on socket /run/postgresql/.s.PGSQL.5432 failed`: the app had no `DATABASE_URL` yet, so Rails looked for a Postgres on the dyno itself.
2. After the Heroku Postgres add-on was attached: `PG::UndefinedTable: relation "users" does not exist`. The database was connected but empty, because nothing had created the tables.

The log line pointed at `use_browser_time_zone`, but that method was not the cause. It is an `around_action` that wraps every action, so any database error inside an action passes through it. The query came from Devise's sign-up page building a new `User`, which reads the `users` table's columns.

**Heroku CI failed every time** at "Preparing test database", `rake db:schema:load`, with `PG::ConnectionBad: connection to server at "127.0.0.1", port 5432 failed: Connection refused`. No Postgres was running in the CI dyno.

Both had one root cause: the repository had none of Heroku's setup files.

- No `Procfile`, so no `release:` line, so no migration ever ran on deploy.
- No `app.json`, so no `environments.test.addons`, so CI had no database.

**Seed data.** `CLAUDE.md` asked for `bin/rails seed:dump` (through the `update-seed-data` skill) before every commit or push, and `finalize-branch` did it as step 3b. The owner no longer wants this.

## 4. Changes

### 4.1 `Procfile` (new)

Before: no file. Heroku used the Ruby buildpack's default, `bin/rails server -p ${PORT:-5000} -e $RAILS_ENV`, and had no release phase.

After:

```
web: bundle exec puma -C config/puma.rb
release: bin/rails db:migrate
```

- `web:` is the line Heroku's Rails 8 guide uses. `config/puma.rb` already reads `PORT`, `RAILS_MAX_THREADS` and `WEB_CONCURRENCY`, so nothing else changes. Once a Procfile exists, Heroku takes the web command from it, so the line has to be there.
- `release:` runs before each new release goes live, after every build and every pipeline promotion. If it fails, the release fails and the version already running stays up. The release phase has a 1-hour timeout and does not run in Heroku CI.

### 4.2 `app.json` (new)

Before: no file. Heroku CI ran with no add-ons.

After:

```json
{
  "environments": {
    "test": {
      "addons": ["heroku-postgresql:in-dyno"],
      "env": {
        "POSTGRESQL_VERSION": "18"
      }
    }
  }
}
```

- `heroku-postgresql:in-dyno` starts a Postgres inside the test dyno and gives it to the app as `DATABASE_URL`. Rails uses `DATABASE_URL` over `config/database.yml` for the adapter, host, port, user, password and database name, so `database.yml` needs no change.
- `POSTGRESQL_VERSION` 18 is the major version of staging's database (18.4).

### 4.3 Seed data rule removed

- **`CLAUDE.md`**: the line "Before committing or pushing a branch, update the base data with the `update-seed-data` skill…" is removed. The `bin/rails seed:dump` command and the `db/seeds/data.yml` code-map entry stay, because the code is still in the app.
- **`.claude/skills/finalize-branch/SKILL.md`**: step "3b. Update the seed data" is removed. The rule about which files the skill may write now names three files instead of four, without `db/seeds/data.yml`.
- **`.claude/skills/update-seed-data/SKILL.md`**: deleted. Its only purpose was the dump before commits.

## 5. Decisions

- **`db:migrate` in the release phase, not `db:prepare`.** I first wrote `db:prepare`, because on an empty database it loads `db/schema.rb` instead of replaying 31 migrations. Then I read Rails' `DatabaseTasks#prepare_all`: when it initializes an empty database it also runs `db/seeds.rb`. On Heroku that raises without `ADMIN_PASSWORD`, and with it, it loads `db/seeds/data.yml` with the owner's real users. `db:migrate` is the command Heroku's release-phase docs use. Staging's database already has every migration, so `db:migrate` only ever runs new ones there.
- **Keep Heroku CI (the owner's choice).** The alternative was to turn Heroku CI off and rely on the GitHub Actions workflow, which runs the same tests plus rubocop, brakeman and bundler-audit. Keeping it costs CI dyno time on each push.
- **In-dyno Postgres in CI, not a normal add-on.** `test/test_helper.rb:8` runs the tests in parallel, and Rails then creates one extra database per worker (`…-0`, `…-1`). Heroku's docs say the normal add-on gives no create or drop access, and that Rails fixtures need the in-dyno database. The in-dyno page implies the limit on creating databases does not apply to it, and CI run 11 confirmed it.
- **Postgres 18 in CI**, matching staging. GitHub Actions keeps 16; the app uses nothing version-specific.
- **`config/database.yml` unchanged.** Its `production:` keys (`database`, `username`, `password`) are all replaced by `DATABASE_URL` on Heroku, so they do no harm.
- **The `update-seed-data` skill deleted, not only unlinked.** The owner said they will not need it. The `seed:dump` task and `lib/seed_data/` stay: removing app code was not asked, and the owner may build a general seed file later.
- **Warnings left alone.** The `bin/bundle` binstub warning is informational. Node is installed because `autoprefixer-rails` needs `execjs`; pinning its version needs a `package.json` and the `heroku/nodejs` buildpack, which nothing requires yet. "Unable to run test with performance-m dynos. Using standard-2x instead" is Heroku's fallback for accounts without Performance dynos.

## 6. How it works now

- **Deploy:** a push to `master` builds on Heroku. Then `bin/rails db:migrate` runs as the release phase, and only if it succeeds does the new code serve traffic, started by `bundle exec puma -C config/puma.rb`. The output of the release phase is in `heroku releases:output -a fitnessapp`.
- **Heroku CI:** on every push, Heroku reads `app.json`, starts Postgres 18 inside the test dyno and sets `DATABASE_URL`. The Ruby buildpack then loads the schema and runs `bin/rails test`.
- **Finalizing a branch:** `finalize-branch` no longer dumps the seed data. `db/seeds/data.yml` stays as it is until someone runs `bin/rails seed:dump` by hand.

To see it work:

```bash
heroku releases -a fitnessapp
heroku releases:output -a fitnessapp
heroku ci -p fitnessapp-pipeline
```

## 7. Tests and verification

- `bin/rails test`: 204 runs, 2608 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: 58 files, no offenses.
- `app.json` parses as JSON.
- The Procfile's web command (`PORT=3999 bundle exec puma -C config/puma.rb`) started locally, and `/users/sign_up` returned 200.
- Read on Heroku: the staging database has all 31 migrations, and sign-up returns 200.

- **Heroku CI run 11** (this branch, commit `2009671`) **succeeded**, the first green run of the pipeline. It started the in-dyno Postgres (18.6) and ran `bin/rails test`: 204 runs, 2608 assertions, 0 failures. The parallel test databases were created without trouble.

Not verified:

- **The release phase.** It runs on the first deploy after the merge.
- **Replaying all 31 migrations on an empty database.** Not run; staging never needs it.

## 8. Every file changed

Five files: 2 new, 2 changed, 1 deleted (plus this doc).

Heroku:

- `Procfile` (new): web process with Puma, release phase running `bin/rails db:migrate`.
- `app.json` (new): in-dyno Postgres 18 for Heroku CI test runs.

Working rules:

- `CLAUDE.md`: the "update the base data before committing or pushing" rule removed.
- `.claude/skills/finalize-branch/SKILL.md`: step 3b (seed data) removed, and the list of files the skill may write is down to three.
- `.claude/skills/update-seed-data/SKILL.md`: deleted.

Doc:

- `doc/heroku-deploy-setup.md`: this document (new).

`doc/Features/Features.md` and `doc/Issues/Issues.md` are unchanged. Neither lists a deploy or CI item, so nothing moved and no potential issues were added.

## 9. Known gaps

- **A brand-new database** (a new production app, or staging's database reset) would get its tables from `db:migrate` replaying all 31 migrations, which has not been tried. If one fails, run `heroku run bin/rails db:schema:load -a <app>` once, then deploy again.
- **Password-reset emails on staging** have a broken link: `config/environments/production.rb:4` still has `host: "http://TODO_PUT_YOUR_DOMAIN_HERE"`, and no mail server is configured. This is separate from this branch.
- **`db/seeds/data.yml` will go stale.** Nothing updates it now. `bin/rails db:seed` still loads it on a new machine, with the data as of this branch.
- **Heroku CI costs** dyno time on every push (standard-2x, billed per second), on top of GitHub Actions running the same tests.
- **Node version** is Heroku's default (26.13.1 since 12 Nov 2026) and will change when Heroku changes the default.

Sources (Heroku Dev Center): [Heroku CI](https://devcenter.heroku.com/articles/heroku-ci), [In-dyno databases](https://devcenter.heroku.com/articles/heroku-ci-in-dyno-databases), [Release phase](https://devcenter.heroku.com/articles/release-phase), [Rails 8 on Heroku](https://devcenter.heroku.com/articles/getting-started-with-rails8), [Rails database connection behavior](https://devcenter.heroku.com/articles/rails-database-connection-behavior), [Heroku Postgres plans](https://devcenter.heroku.com/articles/heroku-postgres-plans), [Ruby support](https://devcenter.heroku.com/articles/ruby-support-reference).
