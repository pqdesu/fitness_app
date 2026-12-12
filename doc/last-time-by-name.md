# last-time-by-name

## 1. Summary

The exercise page's "Last time · Mon 16 Nov: 60×5 · 100×7 · …" line now also appears for a lift with no exercise behind it. `WorkoutLogExercise.previous_for` matches such a lift by its name, where before it gave up and showed nothing. Lifts that have an exercise are matched by it, as before.

- `bin/rails test`: 236 runs, 0 failures. rubocop and brakeman are clean. Two tests were added, one model and one integration. Both failed before the fix.
- Checked against the worktree server (port 3001) with the dev admin's Pec Fly: its page shows "Last time · Mon 16 Nov: 60×5 · 100×7 · 100×4 · 90×3". The owner tried it before finalizing. Not seen in Chrome at phone width, because the Chrome extension was not connected (section 7).

## 2. Timeline

1. The owner gave the go for fix 12 of the audited potential issues, "'Last time' needs the exercise to still exist".
2. The code was read, and the dev data showed where the case actually happens (section 3). In plan mode the approach was set: when there is no exercise, match by name. The owner approved the plan.
3. Tests first: a model test and an integration test were added, and both failed (`unknown keyword: :name`, and no `.last-time` on the page).
4. The fix: `previous_for` gained `name:`, and both callers pass it. All tests, rubocop and brakeman were clean.
5. The server was started on port 3001. The page was fetched signed in as the dev admin and the line appeared. The owner tried it and asked to finalize.

## 3. Starting point

`app/models/workout_log_exercise.rb`:

```ruby
# The user's latest logged entry of an exercise with sets, on a workout dated before a day.
def self.previous_for(user, exercise_id, before:)
  return if exercise_id.nil?

  joins(:workout_log).where(exercise_id:, workout_logs: { user_id: user.id, date: ...before })
                     .where(id: WorkoutSet.select(:workout_log_exercise_id))
                     .order("workout_logs.date DESC, workout_log_exercises.id DESC").first
end
```

It has two callers, both the exercise page (`workout_exercises/show`):
- `WorkoutExercisesController#show` (a planned exercise) passes `@workout_exercise.exercise_id`;
- `WorkoutLogExercisesController#show` (an exercise added while training) passes `@entry.exercise_id`.

A lift (`Lift` concern) keeps its own `name` so that history survives without the exercise. "Last time", though, needed the `exercise_id`.

How a lift ends up with no exercise:
- **A plan row (`WorkoutExercise`)**: not by deleting the exercise. `Exercise has_many :workout_exercises, dependent: :restrict_with_error` refuses to delete an exercise that is on a plan. It can still have none when it is loaded from `db/seeds/data.yml`: `SeedData::Loader#lift_attributes` sets `exercise: exercise_for(user, item)`, which can be nil. The dev database has one, the admin's "Pec Fly" on Push (workout day 1). Its logged sets are linked to exercise 22, so they match by name but not by id. Before the fix its page had no "Last time".
- **A logged exercise (`WorkoutLogExercise`)**: deleting its exercise nullifies it (`has_many :workout_log_exercises, dependent: :nullify`), so an added exercise's own page also lost "Last time".

The issue's text says "a plan row whose exercise was deleted". In practice that plan-row case comes from seed data, and the deleted-exercise case affects logged exercises.

## 4. Changes

1. **`WorkoutLogExercise.previous_for`** takes an optional `name:`. It is used only when there is no `exercise_id`:
   ```ruby
   # The user's latest logged entry of an exercise with sets, on a workout dated before a day. A lift with
   # no exercise (deleted, or a plan row loaded without one) is matched by its name instead.
   def self.previous_for(user, exercise_id, before:, name: nil)
     lift = exercise_id ? { exercise_id: } : { name: }
     return if lift.values.first.nil?

     joins(:workout_log).where(lift).where(workout_logs: { user_id: user.id, date: ...before })
                        .where(id: WorkoutSet.select(:workout_log_exercise_id))
                        .order("workout_logs.date DESC, workout_log_exercises.id DESC").first
   end
   ```
   The rest of the query is unchanged: the user's own workouts, before the date, entries with at least one set, newest first.
2. **`WorkoutExercisesController#show`** passes `name: @workout_exercise.name` (wrapped onto a second line for rubocop's 130 characters).
3. **`WorkoutLogExercisesController#show`** passes `name: @entry.name`. That page's `@last_set` (which pre-fills Add set) comes from `@previous` when the entry has no set yet, so it now also has a value for these lifts.
4. **Tests**: see section 7.

## 5. Decisions

- **Match by name only when there is no exercise.** A lift with an exercise keeps matching by `exercise_id`. Rejected: also adding same-name entries with no exercise for every lift. Nobody asked for that, and since a name is unique only within the catalogue and within one user's own exercises, a private and a catalogue exercise can share a name, and they would be mixed.
- **By name, the match ignores `exercise_id`.** A seed-loaded plan row such as Pec Fly finds entries that are still linked to an exercise, and an orphaned entry finds older ones, linked or not.
- **Exact name match.** Names are stored squished and copied from the exercise (`Lift#normalize_lift`), in English (translated only when shown), so the same exercise always has the same text.
- **A keyword, not a new signature.** Keeping `previous_for(user, exercise_id, before:)` and adding `name:` left the existing test (`previous_for(@user, nil, before:)` is nil) true without touching it.
- **No owner decision was needed.** The handoff listed none, and the code showed no real choice.

## 6. How it works now

- Open the exercise page of a lift with no exercise behind it: a seed-loaded plan row, or an exercise added while training whose exercise was deleted afterwards. If the user has an earlier workout with sets of a lift of the same name, "Last time · <date>: <sets>" shows above Add set.
- Every other lift works exactly as before.
- Cardio still has no "Last time" (the controllers skip it).
- To try it: run `bin/rails server -p 3001 -b 127.0.0.1` from the worktree, sign in as the dev admin and open `/workout_exercises/1` (Pec Fly).

## 7. Tests and verification

- New `test/models/last_time_test.rb`, "previous_for with no exercise finds the latest entry with sets of that name, linked or not". With a nil exercise and the name "Bench press", it finds the newest entry with sets before the date. Before a given day it finds the older entry, which is linked to the exercise. With another name it finds nil, and for another user nil. It failed with `ArgumentError: unknown keyword: :name` before the fix.
- New `test/integration/polish_data_flow_test.rb`, "an exercise page with no exercise behind it finds last time by its name":
  - a plan row created with only a name shows `.last-time` with last week's 100×8;
  - an exercise added while training whose private exercise is then deleted shows last week's 20×12 on `workout_log_exercise_path`.
  It failed with "Expected at least 1 element matching .last-time, found 0" before the fix.
- Full suite: 236 runs, 2998 assertions, 0 failures. `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Live check: on the 3001 server, signed in as the dev admin, `GET /workout_exercises/1` returned "Last time · Mon 16 Nov: 60×5 · 100×7 · 100×4 · 90×3".
- **Not verified:** the page was not looked at in Chrome at phone width. The Claude in Chrome extension was not connected in this session. No markup or CSS changed, and the line is the same element as before. The owner tried it on the 3001 server before finalizing.

## 8. Every file changed (7)

App:
- `app/models/workout_log_exercise.rb`: `previous_for` takes `name:` and matches by it when there is no exercise.
- `app/controllers/workout_exercises_controller.rb`: passes the planned lift's name.
- `app/controllers/workout_log_exercises_controller.rb`: passes the logged lift's name.

Tests:
- `test/models/last_time_test.rb`: new test of the name fallback.
- `test/integration/polish_data_flow_test.rb`: new test of the exercise page, for both kinds of lift.

Docs:
- `doc/last-time-by-name.md`: this file.
- `doc/Issues/Issues.md`: the issue moved to resolved, and one potential issue added.

## 9. Known gaps

- **A re-created exercise doesn't find its history.** When an exercise is deleted and then created again with the same name, the old entries (now with no exercise) are not found from a lift linked to the new exercise, because that lift matches by `exercise_id`. Added to Issues.md as a potential issue.
- **Name only.** Matching by name ignores equipment, as the `exercise_id` match always did.

Issues.md: "'Last time' needs the exercise to still exist" moved from "Potential issues → Home page" to "Issues resolved → Home page". One potential issue was added under "Exercise page": "A re-created exercise doesn't find its old 'Last time'".
