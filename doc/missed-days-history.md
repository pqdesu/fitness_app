# missed-days-history

## 1. Summary

The calendar and the week strip judged every day by the active split's plan now, so an old week trained under another split, or before a workout's weekday changed, showed dotted "missed" days that were never planned then. This branch keeps a history of the plan, as the owner chose, in a new `plan_versions` table: from each date, which split and weekdays were the user's plan. A day before today is now judged by the plan of that date, with that week's moves. Today and the days to come still use the plan now.

Changing a weekday no longer deletes the moves of past weeks: they belong to those weeks' history.

- Tested: `bin/rails test` 236 runs, 0 failures. Rubocop and brakeman are clean.
- Checked in Chrome, and tried by the owner on the worktree server.
- One migration, additive: a new table only.

## 2. Timeline

1. After finalizing fix 9 (`cardio-timer-kind`, PR #64), the owner asked to move on to fix 10 of the audit's 16: "Missed days follow today's plan, even in old weeks" (Potential issues, Home page, from `calendar-month-and-missed-days`). The handoff marked it "owner decision needed".
2. Plan mode. Read `DayStates`, `Split#week_plan`, `WorkoutDayMove`, `WorkoutDay#clear_moves_of_split`, `User#current_split`, the calendar view and the existing calendar tests. Asked the owner:
   - "judge from the plan's start": remember one date, and before it make no missed days;
   - or "keep a full plan history".
   The owner chose **keep a full plan history**. The plan was approved.
3. Tests first:
   - a calendar integration test, which failed: the 11th was not missed;
   - a model test, which failed: `plan_versions` did not exist.
   My first draft of the integration test logged a workout dated in the future (refused by `WorkoutLog`), so I moved that log to a later `travel_to` block before the real run.
4. Migration, `PlanVersion`, the callbacks, then `DayStates` and `clear_moves_of_split`. Rubocop found one line too long, fixed by naming `this_week`.
5. The migration was run on the shared dev database. The backfill was checked against each user's plan now, and all three users matched.
6. Chrome check on port 3001 (section 7). The owner tried it and asked to finalize it and move on.

## 3. Starting point

- `DayStates#planned_on?(date)` asked `@split.week_plan(date)`, where `@split` is `User#current_split` (the active split, or else the first). That was used for every date, in every week, past or future.
  - A week trained under an earlier split was judged by the split now.
  - A week before a workout changed weekday was judged by the new weekdays.
  - So the calendar could dot a day that was never planned then, or ring as "extra" a day that was.
- `WorkoutDay#clear_moves_of_split` (after a weekday change, including a new workout day) deleted every `WorkoutDayMove` of the split, past weeks included. So even a history would have lost the moves of past weeks.

## 4. Changes

### `db/migrate/20261209120000_create_plan_versions.rb` (new)

- **The table `plan_versions`:**
  - `user_id` (FK, `on_delete: :cascade`);
  - `split_id` (FK, `on_delete: :nullify`, nullable);
  - `starts_on` (date);
  - `weekdays` (jsonb, `{"1" => workout_day_id}`, default `{}`);
  - timestamps;
  - a unique index on `(user_id, starts_on)`.
- **Backfill, in SQL** (no app models in the migration): one row per user, with the plan now and `starts_on` set to the user's `created_at` date. The plan is the active split, else the first split by id, as `User#current_split` picks it.
- `down` drops the table.

### `app/models/plan_version.rb` (new)

- **`PlanVersion.record!(user_id)`:**
  - loads the user fresh and builds their plan now (`current_split` and its workout days' `weekday => id`);
  - if the latest version up to today already says exactly that, it does nothing;
  - otherwise it writes the row for `Date.current` with `find_or_initialize_by(starts_on:)`, so several changes in one day leave one row, the last.
- **`#week_plan(date)`:** like `Split#week_plan`, but from the stored weekdays (not the days' weekdays now), with that week's `WorkoutDayMove`s. A workout day deleted since is left out, so no missed day links to a page that no longer exists. Its days are loaded once (`days`).

### Callbacks: when a version is written

- `User`: `after_update { PlanVersion.record!(id) if saved_change_to_active_split_id? }`, plus `has_many :plan_versions, dependent: :delete_all`.
- `Split`: `after_create` and `after_destroy` record, since a first split or a deleted active split changes `current_split`. The FK has already nulled `active_split_id` when `after_destroy` runs.
- `WorkoutDay`: `after_save` when `weekday` changed (which includes a new day), and `after_destroy`. They call `record_plan`, which looks up the split's user and skips when the split is gone, because the split's own callback records then.

They are model callbacks, so every path records: the pages, the seeds, the mock task, the console. A change to a split that is not the plan records nothing, because the latest version already says the same.

### `app/models/day_states.rb`

```ruby
def planned_on?(date) = week_plan(date).key?(date.wday)

def week_plan(date)
  plan = date < @today ? version_on(date) : @split
  return {} unless plan
  @week_plans[[plan, date.beginning_of_week(:sunday)]] ||= plan.week_plan(date)
end

def version_on(date)
  @versions ||= @user.plan_versions.order(:starts_on).to_a
  @versions.reverse.find { |version| version.starts_on <= date } || @versions.first || @split
end
```

- `day_on(date)` is `week_plan(date)[date.wday]`.
- Before the first version, the first one stands in. With no version at all, the split now stands in. So weeks before the history began keep the behaviour they had.
- The header comment says what is judged by what.

### `app/models/workout_day.rb`

`clear_moves_of_split` deletes only moves with `week_start >= WorkoutDayMove.week_start_of(Date.current)`: this week and later still start from the plan again, and past weeks keep their moves for the history. The comment says why.

### Tests

- `test/models/plan_version_test.rb` (new): see section 7.
- `test/integration/dashboard_flow_test.rb`: a new test, "past days are planned or missed by the plan of that time, not by today's".

### `CLAUDE.md`

The code map's `WorkoutDayMove` line now says moves are cleared from this week on, and a new line describes `PlanVersion`.

## 5. Decisions

- **A full history, not a cut-off date** (the owner's choice). A cut-off would have stopped judging old weeks altogether. The history judges them by what they really had.
- **One row per change and day, for the user's plan as a whole (split and weekdays),** rather than separate tables for "active split" and "weekday changes". One lookup answers both, and the row is small.
- **Only past days read the history.** Today and later keep the live `Split#week_plan`, so the Today box, the week strip's labels and moves behave exactly as before, and a missed write can never make today wrong.
- **Recorded by model callbacks, not in controllers.** Every way of changing the plan is covered, including seeds and the mock task. Bulk SQL is not, which is written in the code comment and as a potential issue.
- **Workout days deleted since are left out of an old week,** rather than shown as missed without a link. The calendar's missed-day link needs the workout day.
- **Past weeks' moves are kept** when a weekday changes. Without them, a past week's history would place a moved workout on its old weekday.
- **Backfill from the plan now, from the user's join date.** Nothing earlier is known, and it keeps every week before the deploy exactly as it was shown.

## 6. How it works now

- **A day before today** is judged by the latest version with `starts_on` on or before it (before any, the first one), with that week's moves:
  - "planned" if trained;
  - "missed" if not trained, from the first workout ever logged on, as before;
  - "extra" if trained off that plan.
- **Today and later** use the plan now, as before.
- **The plan changes** by making a split active, making or deleting a split or workout day, or putting a workout on another weekday. From that day, a new version applies to the days that become past.
- **Moving a workout for this week** writes no version. The move is kept with its week, and the history applies it.

## 7. Tests and verification

- **New model test:**
  - three changes on one day are one version;
  - a split that is not the plan records nothing;
  - a save that does not change the weekday records nothing;
  - a weekday change on a later day adds a second version.
- **New integration test,** with `travel_to`. Split PPL is created on 1 Nov with Push Monday, Pull Wednesday and Legs Friday. In the week of the 16th, Pull is moved to Tuesday, and a Push is logged on the 2nd. Pull goes to Thursdays on the 25th. On 3 Dec, Legs is deleted and another split (Upper on Fridays) becomes the plan. November's calendar then shows:
  - the 11th (Wednesday) missed, and the 12th not planned;
  - the 17th (the moved Tuesday) missed, and the 18th not;
  - the 26th (Thursday) missed, and the 25th not;
  - Mondays (the 9th) missed;
  - the 13th (the deleted Legs) not missed.
  On Home, the 4th (Friday, Upper) is planned and the 10th (Thursday) is not.
- **Before the fix,** the integration test failed at the 11th, and the model test failed with `plan_versions` missing.
- **Suite and checks:** `bin/rails test` 236 runs, 3009 assertions, 0 failures. All existing calendar tests passed unchanged: they build the plan "now" and travel back, and the first version stands in for the weeks before it. Rubocop: no offenses. Brakeman: 0 warnings.
- **Migration** on the shared dev database: the backfill matched each user's plan now (3 users).
- **Chrome 158**, server from the worktree on port 3001, as the dev admin, whose active split is UL:
  1. Read November's and December's calendar states.
  2. Made PPL/UL active on the Splits page. November and 1–8 December were unchanged (2 December, a Wednesday, is not dotted, though PPL/UL has Legs on Wednesdays). From today on, Wednesdays 16, 23 and 30 became planned.
  3. Made UL active again. Both months were identical to step 1.

  The check left a second history row for the dev admin, dated 9 December, identical to the first. It is harmless.
- **Not verified:** phone width (no screen changed), and bulk changes made outside the callbacks (none exist in the app).

## 8. Every file changed (12)

- `db/migrate/20261209120000_create_plan_versions.rb`: new table and backfill.
- `db/schema.rb`: the new table.
- `app/models/plan_version.rb`: new, `record!` and `week_plan`.
- `app/models/day_states.rb`: past days read the history.
- `app/models/user.rb`: `plan_versions`, and records on an active split change.
- `app/models/split.rb`: records on create and destroy.
- `app/models/workout_day.rb`: records on a weekday change or destroy; past weeks keep their moves.
- `test/models/plan_version_test.rb`: new model test.
- `test/integration/dashboard_flow_test.rb`: new calendar test.
- `CLAUDE.md`: code map lines for moves and `PlanVersion`.
- `doc/Issues/Issues.md`: the item moved to resolved, and one potential issue added.
- `doc/missed-days-history.md`: this document.

## 9. Known gaps

- **The history starts on the day the migration ran.** Weeks before it are still judged by the plan of that day, and moves deleted earlier by a weekday change cannot come back.
- **A plan changed without the model callbacks** (`update_all`, `delete_all`, raw SQL) is not recorded. Nothing in the app does that today. Recorded as a potential issue.
- **If the plan changes mid-week,** this week's days before today follow the history while the week strip's labels show the plan now. This is rare and only affects that one week.
- **Seeds and the mock task create splits "today".** Their versions start today, and the first version stands in for older weeks, as before.

Items moved in `doc/Issues/Issues.md`: "Missed days follow today's plan, even in old weeks" (Potential issues, Home page) moved to "Issues resolved", Home page. Potential issue added: "The plan's history only knows what the model callbacks saw" (General).
