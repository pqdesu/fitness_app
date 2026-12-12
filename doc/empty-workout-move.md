# empty-workout-move

## 1. Summary

A workout opened and left with nothing in it (an exercise added, then taken out) no longer counts as trained when moving workouts. It is offered in Home's "Move a workout", it moves, "Back to the plan" undoes its move, and another workout of the split can be moved onto its day and trained there. The move rules now use the same "logged" as the calendar: an exercise in it, or its timer started.

- `bin/rails test`: 235 runs, 3000 assertions, 0 failures (1 new test). Rubocop and brakeman are clean.
- Checked in Chrome at 390px as the dev admin. The owner then tried it on the worktree server.

## 2. Timeline

1. The owner finalized fix 5 (`equipment-paused-alert`, PR #60) and asked to move on to the next issue, fix 6 of the 16: "An empty workout blocks 'Move a workout'".
2. Plan mode: one `logged` scope, used by `Split#logs_of_week` and by `Dashboard#movable_days`, plus a regression test. The owner approved it.
3. While writing the test, a fourth place with the same cause was found: the one-workout-per-split-per-day rule. With only the planned change, a workout moved onto a day holding an empty workout could not be trained there. It got the same scope, and the test covers it.
4. The test was written first and failed for the expected reason (Upper missing from the Move pop-up). Then the change. Tests, rubocop, brakeman and the Chrome check followed.
5. The owner tried it on port 3001 and asked to finalize it and move on.

## 3. Starting point

`WorkoutLog#logged?` (`started_at.present? || workout_log_exercises.any?`) is what the calendar, the week's totals, Recent workouts and "Last time" use to decide that a workout was done. A log can exist with nothing in it, for example when its only exercise is taken out again. Those places ignore such a log.

Four places counted **every** log instead:

| Place | What it did with an empty workout |
|---|---|
| `Dashboard#movable_days` | left that workout out of "Move a workout" (and with nothing else to move, the Move link disappeared) |
| `Split#week_move_error` (through `logs_of_week`) | refused the move: "Lower is already logged this week"; an empty workout on today also refused moving another one onto today: "today already has a workout logged in …" |
| `Split#undoable_week_moves` (through `logs_of_week`) | "Back to the plan" kept the move as if the workout had been trained |
| `WorkoutLog#only_workout_of_its_split_that_day` | refused the first set of another workout of the split on that day: "Upper is already logged on … in UL" |

## 4. Changes

### `app/models/workout_log.rb`

A new scope, `logged?` in SQL, next to `with_entries`:

```ruby
# logged? in SQL: the timer was started or an exercise is in it.
scope :logged, -> { where.not(started_at: nil).or(where(id: WorkoutLogExercise.select(:workout_log_id))) }
```

`only_workout_of_its_split_that_day` looks only among logged workouts:

```ruby
# A workout left empty is not one (logged?), so it does not hold the day.
other = user.workout_logs.logged.joins(:workout_day).where(date:).where.not(id:)
            .find_by(workout_days: { split_id: workout_day.split_id })
```

### `app/models/split.rb`

`logs_of_week`, the one source of `week_move_error` and `undoable_week_moves`:

```ruby
# Only workouts logged (logged?): one left empty is not trained, as on the calendar.
def logs_of_week(date)
  user.workout_logs.logged.where(date: date.all_week(:sunday), workout_day_id: workout_day_ids)
end
```

### `app/models/dashboard.rb`

`movable_days` keeps only logged workouts before taking their workout days. `week_logs` already preloads `workout_log_exercises` (`with_sets`), so `logged?` costs no extra query:

```ruby
logged_day_ids = week_logs.values.flatten.select(&:logged?).filter_map(&:workout_day_id)
```

### `test/integration/week_moves_flow_test.rb`

New test, "a workout left empty is not trained: it can still be moved, and another can take its day". It uses split Upper (Mon) / Lower (Wed) on Monday 2026-11-23, with an empty Upper log today:
- the Move pop-up offers Upper;
- moving Upper to Thursday succeeds with no alert;
- "Back to the plan" puts it back on Monday;
- moving Lower onto today (Upper swaps to Wednesday) succeeds, and Lower's first set today is added ("Set 1 added").

Before the change it failed on the first assertion. The existing tests are unchanged and still pass, including "Lower is already logged this week" for a trained workout and the logging flow's "Push is already logged on … in PPL".

## 5. Decisions

- **"Logged" means `logged?` (an exercise in it or the timer started), not `with_entries` (a set or a cardio row).** It is what the calendar uses to fill a day, so Move and the calendar agree. A workout with an exercise added but no set yet, or with its timer started, still cannot be moved, as before.
- **One SQL scope at the root rather than four filters.** `logs_of_week` feeds two of the four places, so the scope fixes both at once. The validation uses it too. `movable_days` works on logs already loaded, so it uses the Ruby `logged?`.
- **The one-per-day rule was included although the issue did not name it.** Without it the fix would have moved the trap one step: the move succeeds, then the first set is refused. This was decided during implementation, after plan approval, and reported to the owner.
- **Empty logs are not deleted.** Deleting them when a workout moves was rejected, because it would remove records (and any notes on them) without being asked. They stay in History as "Nothing logged", as they already did.

## 6. How it works now

- An empty workout (no exercise, timer never started) is treated as not done everywhere a move is decided: in the pop-up, when moving, in "Back to the plan", and in the one-workout-per-split-per-day rule.
- A workout with an exercise in it or its timer started is trained, as before. It is left out of Move, refused if moved, and kept by "Back to the plan".
- The empty log stays on its own date. Sets added to the moved workout go to a new session on its new day.

To try it: open a workout planned this week that is not trained yet, add an exercise and take it out again. Then go Home → Move. The workout is listed and can be moved, and "Back to the plan" returns it.

## 7. Tests and verification

- `bin/rails test`: 235 runs, 3000 assertions, 0 failures.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: 0 warnings.

In Chrome, with the server from the worktree on port 3001, signed in as the dev admin from `db/seeds.rb`, whose split "UL" is Mon Upper, Tue Lower, Fri Upper, Sat Lower (Wed 9 Dec 2026 is a rest day). The page was in a 390px frame, sized from script:
1. Barbell row was added to Tuesday's Lower (date 2026-12-08). Home's Move then listed Upper Monday, Upper Friday and Lower Saturday: the trained Lower was left out, as before.
2. Barbell row was taken out ("removed from this workout"), leaving the workout empty. Move then listed Lower Tuesday again. Moving it to Thursday gave "Lower is on Thursday this week", and "Back to the plan" gave "This week is back to the plan." with Lower back on Tuesday.
3. Upper was opened today and emptied the same way. Lower was moved onto today ("Lower is on Wednesday this week"). An exercise and a set (50 kg × 8) were added to it: "Set 1 added." Home then showed "Lower day", logged today, and Move no longer offered Lower.

The Chrome check left data in the shared development database, on the dev admin: Lower moved to Wed 9 Dec with Barbell row 50 × 8, and two empty workouts (Upper on Wed 9 Dec, a rest-day workout, and Lower on Tue 8 Dec).

Not verified: a real phone.

## 8. Every file changed (6)

- `app/models/workout_log.rb`: the `logged` scope; the one-per-day rule skips empty workouts.
- `app/models/split.rb`: `logs_of_week` counts only logged workouts.
- `app/models/dashboard.rb`: `movable_days` counts only logged workouts.
- `test/integration/week_moves_flow_test.rb`: one test.
- `doc/Issues/Issues.md`: the issue moved to "Issues resolved", and one potential issue added.
- `doc/empty-workout-move.md`: this document.

## 9. Known gaps

- **An empty workout filled again later.** It no longer holds its day, so another workout of its split can be trained on that day. The empty one can still get exercises from its own page (History). If that happens, the split has two logged workouts on one day: the one-per-day rule runs only when a workout is created or its date changes. Found by reading the code, not seen in use. Recorded as a potential issue.

Items moved in `doc/Issues/Issues.md`: "An empty workout blocks 'Move a workout'" moved from Potential issues (Home page) to "Issues resolved" (Home page). Potential issue added: "An empty workout filled again later can make two workouts of one split on a day" (General).
