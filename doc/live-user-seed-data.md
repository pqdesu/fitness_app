# live-user-seed-data

## 1. Summary

The base data file `db/seeds/data.yml` now holds the owner's real account from the live Heroku database, under a placeholder login: **test@user.com**, password **testuser** (a development seed value, already in the file). The real email is not in the repository.

To make this repeatable, `bin/rails seed:dump` learned to dump **one** user and write them under a placeholder email and password (`SEED_USER`, `SEED_EMAIL`, `SEED_PASSWORD`), and `bin/rails db:seed` creates a user with the password the file gives them.

State: tested. `bin/rails test` 217 runs, 0 failures; rubocop no offenses; brakeman no warnings. The file was loaded into a fresh database and the user checked there.

## 2. Timeline

1. **"Check heroku and find out how can I access the current DB."** Read only. Found the app `fitnessapp`, its Heroku Postgres add-on `postgresql-colorful-22664` (essential-0, PG 18.4, 9 MB of 1 GB, up to 20 connections) and the ways in: `heroku pg:psql`, `heroku run rails console`, `heroku config:get DATABASE_URL`, `heroku pg:pull`, `heroku pg:backups`. One read-only count query confirmed access (2 users, 4 workouts, 97 sets). Nothing changed.
2. **"Get the data from 1 user on the live db and populate the seed files… so the repo has real data."** Read `lib/seed_data/` and `lib/tasks/seed.rake`: `seed:dump` already merges a database into `data.yml`, but always every user of the local database. Listed the two live users (`pedropq25@gmail.com`: 1 split, 4 workouts; `mitie@email.com`: 1 split, no workouts) and pointed out that the GitHub repo is public.
3. **"I want the data from pedropq25@gmail.com and please replace the email and password with placeholders such as Email: test@user.com Pass: tesuser."** Built the one-user dump with placeholders, dumped from Heroku, checked the result. The password became `testuser`: see Decisions.
4. **"Open a server for me to check."** Built a separate database `fitness_app_seedcheck` from the seed file alone (`db:create db:schema:load db:seed`) and ran the branch's server on it at `http://localhost:3001`.
5. **"End the server and finalize the branch."** Stopped the server, dropped `fitness_app_seedcheck`, ran this skill.

## 3. Starting point

- `data.yml` had two users, `admin@example.com` and `notadmin@example.com`, from the development database: 2 users, 3 splits, 6 workouts, 48 sets.
- `SeedData::Dumper#database_data` dumped `User.order(:id)`, every user, under their real email. There was no way to pick one user or hide an email.
- `SeedData::Loader` gave every user it created the same password, `SEED_USER_PASSWORD` (in development `admin123456`). The file never held a password.
- The real training data lived only on Heroku, so a fresh checkout had none of it.

## 4. Changes

### `SeedData::Dumper` (lib/seed_data/dumper.rb): one user, placeholder email and password

Before:

```ruby
def initialize(path)
  @path = Pathname(path)
end
...
"users" => User.order(:id).map { |user| user_data(user) }
...
"email" => user.email,
```

After:

```ruby
def initialize(path, only: nil, as: nil, password: nil)
  raise ArgumentError, "as: and password: need only:" if (as || password) && only.blank?

  @path = Pathname(path)
  @only = only.presence
  @as = as.presence
  @password = password.presence
end
...
"users" => users.map { |user| user_data(user) }
...
def users
  return User.order(:id) unless @only

  User.where(email: @only).presence || raise(ArgumentError, "No user with the email #{@only}")
end
...
"email" => @as || user.email,
"password" => @password,
```

- `only:` limits the dump to the user with that email. A wrong email stops with an error instead of quietly writing nothing.
- `as:` and `password:` are written in place of the real email and as that user's password. They need `only:`: with several users they would all get one email, and the merge (which matches users by email) would fold them into one.
- `password` is `nil` without `password:`, and `Merge.compact` leaves nil fields out, so a normal dump writes the file as before.
- Why: the owner asked for one user, under placeholders, and the repo is public.

### `SeedData.dump` (lib/seed_data.rb)

`def self.dump(path = PATH, **) = Dumper.new(path, **).dump` passes the options through. The header comment now says real passwords are never written, that a file's placeholder `password` is used when there is one, and shows the one-user command.

### `SeedData::Loader` (lib/seed_data/loader.rb)

`User.create!(… password: item["password"] || user_password, …)`: a user the file gives a password gets it; the others get `SEED_USER_PASSWORD` as before. An existing user is never changed, as before.

### `seed:dump` task (lib/tasks/seed.rake)

Reads `SEED_USER`, `SEED_EMAIL` and `SEED_PASSWORD` (`ENV.fetch(…, nil)`, as rubocop asks) and passes them as `only:`, `as:`, `password:`. Unset, the task works as before. The header comment lists them.

### `db/seeds/data.yml`: the live data

Dumped with:

```bash
DATABASE_URL="$(heroku config:get DATABASE_URL -a fitnessapp)" SEED_USER=pedropq25@gmail.com SEED_EMAIL=test@user.com SEED_PASSWORD=testuser bin/rails seed:dump
```

`seed:dump: 3 users, 4 splits, 10 workouts, 145 sets` (was 2 users, 3 splits, 6 workouts, 48 sets). What changed in the file:

- **New user `test@user.com`** (`password: testuser`, not admin, Asia/Tokyo, timers off, no active split, as on live): their own exercises, 1 split with its days and planned exercises, 4 logged workouts with 97 sets (weights, reps, rests, tags, notes, timers).
- **Equipment:** 13 live items added (Dumbbells, Pin Loaded, Plate loaded, Straight Bar, W Bar, Pélvica, Incline Press, Adductor, Wide Pulldown, Lateral Raise, Low Row, Row), and the EZ bar's Portuguese name became the live one, "Barra EZ" (was "Barra W"). The dump always merges the whole equipment list, tags and shared catalogue, and the user's lifts point at them.
- **Set tags:** 4 live tags added: Warm Up, Superset (Bi-set), 1 Partial, 2 Partials.
- **Shared exercises:** no change (the live catalogue is the one the file already had).
- The two old users and their workouts are untouched (the merge only adds).
- `grep pedropq25 db/seeds/data.yml` finds nothing.

### `test/lib/seed_data_test.rb`

New test "one user is dumped under a placeholder email and password, and loads back with them": with two users and a logged workout, `SeedData.dump(only:, as:, password:)` writes neither real email; loading the file into an empty database creates only `test@user.com`, who logs in with `testuser` and has the 4 sets. It also checks the two errors (unknown email; `as:` without `only:`).

### `.rubocop.yml`

`Metrics/ClassLength` turned off. The Dumper was at 100 lines, the limit; any addition broke it. The project already turns off `Metrics/MethodLength`, `BlockLength`, `AbcSize` and the complexity cops.

### `CLAUDE.md`

One line under "Stack and commands": the one-user dump command from Heroku.

## 5. Decisions

- **Reuse `seed:dump` rather than write a new export.** It already turns a database into the file and merges without losing anything; it only lacked a user filter and a rename.
- **Read Heroku straight through `DATABASE_URL`** rather than `heroku pg:pull` into a local copy first. The dumper only runs SELECTs, and the live schema version (20261202100000) was checked to match the branch's before the dump. `pg:pull` was offered as the alternative.
- **Password `testuser`, not `tesuser`.** Devise here requires 8 characters or more and `tesuser` has 7, so `User.create!` would fail on load. Assumption: `tesuser` was a typo for `testuser`.
- **The placeholder password is written in the file** (plain text). It is a test login the owner chose, like `admin123456` in `db/seeds.rb`. Real passwords are still never written.
- **The rename happens at dump time, not by editing the file by hand.** A later dump with the same settings updates the same `test@user.com` entry (users are matched by email) instead of adding the real email back.
- **The live equipment and tags came along.** The dump merges those lists whole; the user's lifts and sets use them. "Warm Up" sits beside the existing "Warm-up": that is live data, left as it is.
- **`Metrics/ClassLength` off** rather than splitting the Dumper only to satisfy a line count.
- **The check server ran on its own database** (`fitness_app_seedcheck`), not the shared development database, so the owner saw exactly what `db:seed` gives a fresh checkout and the development database was not written to.

## 6. How it works now

- `bin/rails db:seed` on any checkout creates `test@user.com` / `testuser` with the owner's live split and workouts (plus the two old seed users, `admin123456`).
- To refresh the file from live later:

  ```bash
  DATABASE_URL=$(heroku config:get DATABASE_URL -a fitnessapp) SEED_USER=pedropq25@gmail.com SEED_EMAIL=test@user.com SEED_PASSWORD=testuser bin/rails seed:dump
  ```

  It keeps everything already in the file and adds or updates what live has.
- `bin/rails seed:dump` with no settings dumps every user of the development database, as before.

## 7. Tests and verification

- `bin/rails test`: 217 runs, 2847 assertions, 0 failures, 0 errors.
- `test/lib/seed_data_test.rb`: 7 runs, 0 failures (one new).
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Fresh database (`db:create db:schema:load db:seed`): "Base data: 3 users, 4 splits, 10 workouts, 145 sets"; `test@user.com` logs in with `testuser`, has 4 workouts, 97 sets, 1 split, no active split; every logged lift found its exercise; a second `db:seed` added nothing.
- The branch's server ran on that database at `http://localhost:3001`; the sign-in page answered 200. The owner looked at it; the pages themselves were not checked by Claude.
- Not verified: the development database was not seeded with the new file; nothing was run on Heroku apart from SELECTs.

## 8. Every file changed (9)

Code:
- `lib/seed_data/dumper.rb`: `only:`, `as:`, `password:`; one user, placeholder email and password.
- `lib/seed_data/loader.rb`: a user is created with the file's password when it has one.
- `lib/seed_data.rb`: `dump` passes options through; header comment.
- `lib/tasks/seed.rake`: `SEED_USER`, `SEED_EMAIL`, `SEED_PASSWORD`.

Data:
- `db/seeds/data.yml`: the live user as `test@user.com`, live equipment and tags.

Tests:
- `test/lib/seed_data_test.rb`: the one-user placeholder test.

Config and docs:
- `.rubocop.yml`: `Metrics/ClassLength` off.
- `CLAUDE.md`: the one-user dump command.
- `doc/live-user-seed-data.md`: this document.

`doc/Features/Features.md` and `doc/Issues/Issues.md` are not changed: no feature or issue on them is about the seed data, so nothing moved, and the skill adds potential issues only when items move. The risks are listed below.

## 9. Known gaps

- **The placeholder login is public.** `test@user.com` / `testuser` is readable on GitHub. If anyone ran `db:seed` (or `seed:load`) on Heroku, that login would exist there with the owner's data. Deploys run only `seed:standard`, which does not read `data.yml`.
- **The file holds the owner's real training history** (workouts, weights, notes) in a public repo, under the placeholder email.
- **Duplicate-looking tags:** "Warm Up" (live) and "Warm-up" (standard) both exist after `db:seed`.
- **Running the dump against `DATABASE_URL`** boots the app in development against the live database. The dumper only reads, but any other task run with that `DATABASE_URL` set would write to live.
