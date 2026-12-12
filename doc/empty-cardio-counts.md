# empty-cardio-counts

## 1. Summary

History now says "1 exercise · no time yet" for a Cardio workout whose exercise has nothing timed yet, where it said "1 exercise · 0 sets". The wide screen's Sets column says "no time yet" instead of "0". This matches the Today box, which already said "no time yet" for the same workout.

- `bin/rails test`: 235 runs, 0 failures. rubocop and brakeman are clean. One integration test was added, and it failed before the fix.
- Checked in Chrome at 390px and desktop width, with a short-lived empty Cardio workout of the dev admin, deleted afterwards. The owner tried it before finalizing.

## 2. Timeline

1. The owner gave the go for fix 15 of the audited potential issues, "An empty Cardio workout reads '0 sets'".
2. The code was read (section 3). In plan mode the approach was set: History uses the Today box's rule. The owner approved the plan.
3. Test first: a new test in `cardio_flow_test.rb` failed with "1 exercise · 0 sets".
4. Built in `workout_logs/index` and both locale files. Tests, rubocop and brakeman were clean.
5. Checked in Chrome on the 3001 server with a test Cardio workout (Thu 10 Dec, Stationary bike, no rows). The owner tried it and asked to finalize and move to the next issue. The test workout was deleted then.

## 3. Starting point

- `app/views/workout_logs/index.html.erb` writes each workout's counts:
  - phone: `time_parts([t(".exercise_count", count: exercises), *sets_and_time_parts(sets, cardio)])`;
  - wide screen: `sets`, plus `· <time>` when there is cardio time.
- `LiftsHelper#sets_and_time_parts` writes "N sets" when there are sets, or when there is no time either. So a workout with no sets and no time read "0 sets".
- A Cardio workout (`WorkoutLog::CARDIO`, started from the Today box on a rest day) holds only cardio exercises (`ExercisePicker#picker_scope`), which have no sets. With an exercise added but nothing timed, History read "1 exercise · 0 sets".
- The Today box already decides this itself (`pages/_today_box`):
  ```erb
  <% cardio_waiting = rest_log.workout == WorkoutLog::CARDIO && done.cardio_seconds.zero? %>
  ```
  and then says "no time yet".
- The issue names `summary_counts`, but that helper is used only on a split workout day's page (`workout_days/show`), which is never a Cardio workout.

## 4. Changes

1. **`app/views/workout_logs/index.html.erb`:**
   ```erb
   <%# A Cardio workout (cardio exercises only) with no time yet says so, as the Today box does, not "0 sets". %>
   <% no_time = log.workout == WorkoutLog::CARDIO && cardio.zero? %>
   ```
   - The phone line uses `*(no_time ? [t(".no_time_yet")] : sets_and_time_parts(sets, cardio))` after the exercise count.
   - The wide Sets cell shows `t(".no_time_yet")` when `no_time`, and otherwise what it showed before.
   - A workout with no exercise still reads "Nothing logged" or "Timer only" (`exercises.zero?` comes first, as before).
2. **`config/locales/workout.en.yml`:** `workout_logs.index.no_time_yet: "no time yet"`, lower case like "2 sets" in the same line.
3. **`config/locales/workout.pt-BR.yml`:** `workout_logs.index.no_time_yet: "sem tempo ainda"`, the Today box's Portuguese wording.
4. **`test/integration/cardio_flow_test.rb`:** a new test (section 7).

## 5. Decisions

- **The Today box's rule, in History's view.** It is the same check (`workout == WorkoutLog::CARDIO` and no cardio time), so the two places agree. Rejected: a `cardio:` option on `LiftsHelper#sets_and_time_parts`. It has five other callers (Recent workouts, the Today box, the month page, `summary_counts`, `sets_and_time`) that never meet this case: Recent workouts skip workouts without entries, and the Today box already handles it.
- **`summary_counts` left alone.** It never shows a Cardio workout. A split workout with a lift and no set yet still reads "1 exercise · 0 sets", which is true.
- **The wide Sets column changed too.** Same workout, same row, so the two layouts say the same.
- **A new key in History's own scope** rather than reusing `lifts_helper.no_time_yet` ("No time yet", capitalised for a chip) or `pages.today_box.no_time_yet` (another page's lazy key).

## 6. How it works now

- Start a Cardio workout on a rest day (Today box → Cardio) and add a cardio exercise without timing it. History reads "1 exercise · no time yet" on a phone, and "1" / "no time yet" in the Exercises / Sets columns on a wide screen. In Portuguese: "1 exercício · sem tempo ainda".
- Once a row with a time is added, it reads "1 exercise · 30 min", as before.
- Every other workout reads as before.

## 7. Tests and verification

- New `test/integration/cardio_flow_test.rb`, "an empty Cardio workout says no time yet in History, not 0 sets":
  - on a rest day, a Cardio workout is started with the treadmill;
  - History's `.history-counts` reads "1 exercise · no time yet", the wide cell (`td.d-md-table-cell`) reads "no time yet", and "0 sets" is nowhere on the page;
  - after a 30-minute row, it reads "1 exercise · 30 min", and "no time yet" is gone.
  It failed with "1 exercise · 0 sets" before the fix.
- Full suite: 235 runs, 3000 assertions, 0 failures, including `test/lib/locale_keys_test.rb` (both files have the key). `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Chrome, on the worktree server (3001), as the dev admin: a Cardio workout made for the check (Thu 10 Dec, Stationary bike, no rows).
  - Desktop: its row's cells read "Thu 10 Dec · Cardio · Deleted · 1 · no time yet", and the page has no "0 sets".
  - 390px frame: "1 exercise · no time yet". Tue 24 Nov's timed Cardio still reads "1 exercise · 45 min 50 s".
  - The test workout was deleted afterwards (shared dev database).
- **Not verified:** the Portuguese line in the browser (switching would have changed the dev admin's saved language; the key is covered by the locale test).

## 8. Every file changed (6)

App:
- `app/views/workout_logs/index.html.erb`: "no time yet" for a Cardio workout with no time, on both layouts.
- `config/locales/workout.en.yml`: the English text.
- `config/locales/workout.pt-BR.yml`: the Portuguese text.

Tests:
- `test/integration/cardio_flow_test.rb`: the new test.

Docs:
- `doc/empty-cardio-counts.md`: this file.
- `doc/Issues/Issues.md`: the issue moved to resolved, and one potential issue added.

## 9. Known gaps

- The rule is written twice, in the Today box and in History. If the meaning of an empty Cardio workout changes, both need changing.
- Seen in the dev data, not changed here (one fix per branch):
  - Exercise 7, "Barbell row", is in the Cardio group, probably left over from earlier testing.
  - Every Cardio workout shows "Deleted" in History's Split column, because a Cardio workout has no split workout behind it. That is how it is on `master`.
  Both were reported to the owner.

Issues.md: "An empty Cardio workout reads '0 sets'" moved from "Potential issues → Home page" to "Issues resolved → Home page", the area it is listed under. One potential issue was added under "General": "A Cardio workout shows 'Deleted' as its split in History".
