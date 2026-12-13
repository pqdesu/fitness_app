# Rest day workout: Continue on Home, and the week strip opens it

Branch `rest-day-continue-button` (created as `claude/rest-day-continue-button-8a274c`, renamed before the first push).

## 1. Summary

When the owner trained anyway on a rest day, Home kept showing a rest day: the title "Rest day", a "Logged today · Pull, 1 set" line, "Show workouts" and only a Cardio button, with no way back to the workout being trained. On the week strip, tapping today opened "Add a workout day" instead of that workout.

Now, once a workout trained on a rest day is logged (its timer started, or an exercise or a set added), Home's Today box looks exactly like a planned day's: "Pull day" as the title, a small "Rest day" chip under it, today's summary and exercises (or last time), and a full-width **Continue** button back to that workout. On the week strip, a day off the plan that was trained opens that workout (planned and moved days already opened theirs).

A test that failed every Sunday (`exercises_flow_test.rb`, the admin deleting from the "Add exercises" modal) now runs on a fixed Monday.

State: the full suite passes (247 runs, 0 failures, on Sunday 2026-12-13), rubocop reports no offenses. The Today box was checked in Chrome at desktop width; the week strip change and phone width were not checked in the browser (see 7).

## 2. Timeline

1. **Owner:** "when I train anyway on a rest day, after going to the home page the cardio button is there but no continue button. I want to have the same continue button and layout as if I am working out on a planned day. If I start the workout timer or add a set/exercise the button has to appear. Check the current code and investigate why this happens and plan a fix." Then: "This only happens when I workout on a rest day."
   - Traced the Today box (`pages/_today_box.html.erb`) and `Dashboard`; found the cause (section 3) and gave a plan. Three existing tests checked the old rest-day line, so the plan asked first before changing them.
2. **Owner:** "Yes, build it."
   - Changed `Dashboard#today_log`, added `#today_name`, changed `#last_log`, the Today box and the rest-day pop-ups; changed the three approved assertions and added new tests. Checked Home in Chrome on a throwaway user (deleted afterwards).
3. **Owner:** "let me try it and see it first."
   - Ran the worktree's server on port 3011.
4. **Owner:** "currently on the weekly view when I click today, which I have started the timer it shows the add a workout not the workout I did today. Make sure it shows the workout I am currently doing if I click the day that I trained it, planned or moved or extra."
   - Found that planned and moved days already link to their workout day; a day off the plan always linked to "add a workout day". Made a trained day off the plan link to its workout, and added `training_path`, shared with Continue. One existing test asserted the old label ("Tuesday: add a workout day, trained off the plan"); asked first.
5. **Owner:** "Yes, change it."
   - Changed that assertion to the new label and its link.
6. **Owner:** "finalize it." The finalize skill stopped: one test failed. It was `exercises_flow_test.rb:119`, which failed on unchanged `master` too.
7. **Owner:** "why do I need to wait? explain please." Explained: the test opens a Monday workout with no date; on a Sunday that Monday is still to come, and a workout still to come has no "Add exercises" modal.
8. **Owner:** "okay so please fix the test to also work on sundays." The test now travels to a Monday first.
9. **Owner:** "Finalize it."

## 3. Starting point

`Dashboard#today_workout` is the split's plan for today (`week_plan[today.wday]`, with this week's moves). Everything in the Today box hung on it:

```ruby
def today_log
  return @today_log if defined?(@today_log)
  @today_log = today_workout && sessions_of_today_workout.session_of(today_workout.day, today)
end
```

On a rest day `today_workout` is `nil`, so `today_log` was `nil` too, even with a workout started from "Train as extra" (the workout day's page on today's date) or from "Something else" (`workout_logs#new`, a workout outside the split). The view then took its rest-day branch (`if today_workout.nil?`), which lists today's logs as lines, the "Show workouts" fold, and in its foot only the Cardio button. The Continue button lives in the `if today_workout` branch only.

"Move to today" did not have the problem: a move puts the workout into `week_plan`, so `today_workout` is set.

On the week strip (`splits/_week`, Home passes `plan:`), a weekday with a workout day in that week's plan links to `workout_day_path(day)`. Every other weekday linked to `new_split_workout_day_path` (or to the split, for a day whose workout was moved away), whatever was logged on it; its label read "Sunday: add a workout day", with ", trained off the plan" appended when trained.

## 4. Changes

### `Dashboard#today_log`, `#today_name`, `#last_log` (`app/models/dashboard.rb`)

Before: see section 3. After:

```ruby
@today_log = if today_workout
  sessions_of_today_workout.session_of(today_workout.day, today)
else
  week_logs.fetch(today, []).find { |log| log.logged? && log.workout != WorkoutLog::CARDIO }
end

def today_name
  today_workout&.day || today_log&.workout
end
```

`last_log` now looks up the last session by `today_name` instead of `today_workout.day`. `today_summary` and `today_lifts` read `today_log`, so they follow without change.

Reason: "logged" is `WorkoutLog#logged?` (timer started or an exercise added), exactly the owner's "If I start the workout timer or add a set/exercise the button has to appear". A Cardio workout keeps its own "Continue cardio" button, as before.

### Today box (`app/views/pages/_today_box.html.erb`)

- The heading tests `today_name` instead of `today_workout`, so a workout trained anyway shows "Pull day". Under the title, `chip chip-rest` "Rest day" when `today_log.rest_day?` (the mark the log already carries). The "moved from" line is guarded by `today_workout`.
- The rest-day branch runs only when `today_name` is nil. Otherwise the planned-day body: today's summary and exercises, or "never logged" (with `today_name`), or last time.
- Foot: a new `elsif today_log` shows `link_to t(".continue"), training_path(today_log), class: "btn btn-primary w-100"`, the same button as a planned day's.

### Rest-day pop-ups (`app/views/pages/_today_popups.html.erb`)

`if dashboard.today_workout.nil?` became `if dashboard.today_name.nil?`: the pop-ups belong to the "Show workouts" fold, which is no longer drawn once a workout is trained anyway.

### `training_path` (`app/helpers/calendar_helper.rb`)

```ruby
def training_path(log)
  log.workout_day ? workout_day_path(log.workout_day, date: log.date) : workout_log_path(log, from: "dashboard")
end
```

The page a logged workout is trained on: its workout day's page on its date, or for a workout outside the split its own page. Used by Continue and by the week strip, so both lead to the same place. It first went into `ApplicationHelper`, which rubocop then found too long (`Metrics/ModuleLength`, 103/100); `CalendarHelper` is about where a day leads, next to `day_title`.

### Week strip (`app/views/splits/_week.html.erb`, `app/views/pages/dashboard.html.erb`)

Home now passes `logs: dashboard.week_logs.transform_keys(&:wday)`. In the strip, a weekday with no workout day in that week's plan takes its logged workouts (`trained`):

- one: `training_path` (the same page as Continue);
- several: `day_logs_path`, History's list of that day, as the calendar does;
- none: as before (the split, or "add a workout day").

Its label names the workout: "Sunday: Pull, trained off the plan" (the existing `.day` key plus the existing `.extra` suffix; no new text). Planned and moved days are unchanged: they already opened their workout day. The split page passes no `logs:`, so its strip shows only the plan.

### Sunday-only test failure (`test/integration/exercises_flow_test.rb`)

"an admin deletes an exercise from the Add exercises modal" creates Monday workout days and opens them with no date. With no date the page uses this week's Monday (weeks run Sunday to Saturday); on a Sunday that Monday is still to come (`upcoming = @date > Date.current` in `workout_days/show`), and a day to come shows no "Add exercises" modal, so `.picker-row` was not found. The test now starts with `travel_to Time.zone.local(2026, 11, 16, 12)` (a Monday), with a one-line comment; its checks are unchanged. The owner asked for this fix on this branch.

### Tests

- `week_moves_flow_test.rb`:
  - the "Train as extra" test now checks Home shows "Pull day", "Logged today · 1 exercise · 1 set", the Rest day chip, Continue to `workout_day_path(planned, date: today)`, no Cardio button and no "Show workouts" fold;
  - the "workout outside the split" test checks that an exercise with no set gives Continue, and that Continue and the week strip's today lead to the logged workout's page; its summary line is now "Logged today · 1 exercise · 1 set";
  - new test: on a rest day, opening a workout leaves Home as a rest day with Cardio, and starting its timer alone gives "Pull day", the chip, Continue, and the week strip's today linking to that workout with the label "Tuesday: Pull, trained off the plan" (never "add a workout day").
- `cardio_flow_test.rb`: the rest-day summary line is now "Logged today · 1 exercise · 30 min" (approved by the owner).
- `dashboard_flow_test.rb`: the week strip's extra day is "Tuesday: Pull, trained off the plan" and links to that workout (approved by the owner).

## 5. Decisions

- **Same layout as a planned day, Cardio button gone once trained.** The owner asked for "the same continue button and layout as if I am working out on a planned day"; a planned day has no Cardio button. A rest day with nothing started, or only Cardio, is unchanged.
- **The "Rest day" chip stays in the header.** Without it the box would no longer say it is a rest day; the chip was already shown on the old rest-day line. A small addition, not asked for in words.
- **Which workout when several were trained on a rest day:** the first logged non-Cardio one (by id), like a planned day, which also shows one. Alternative rejected: listing them all, which is the old rest-day layout.
- **The week strip's link for a trained day off the plan:** the same page as Continue (`training_path`), so tapping today and tapping Continue agree. For several workouts on one day, History's list of the day, as the calendar does. The visible label under the circle stays empty (only the spoken label and tooltip name the workout); not asked for.
- **The Sunday test fix on this branch**, not its own: it blocked finalizing, and the owner asked for it here.

## 6. How it works now

1. On a rest day Home shows "Rest day", "Show workouts" and the Cardio button.
2. Open a workout with "Train as extra" (or "Something else"). Opening it logs nothing, so Home is unchanged.
3. Start its timer, or add an exercise or a set: the workout is logged (`logged?`). Home now shows "Pull day" with the Rest day chip, the planned-day body, and **Continue**. Continue opens the workout day's page on today (or, for a workout outside the split, the logged workout's page).
4. The week strip's today (a light ring, `is-extra`) opens the same page. Any other day of the week trained off the plan opens its workout, or History's list of the day when there were several.

To try it: `bin/rails server -p 3011` in this branch, then on a rest day follow the steps above.

## 7. Tests and verification

- `bin/rails test`: 247 runs, 3105 assertions, 0 failures, 0 errors (Sunday 2026-12-13).
- `bundle exec rubocop`: no offenses.
- The failing Sunday test was first run on unchanged `HEAD` in a temporary worktree: it failed there too, so it was not caused by this branch.
- In Chrome (desktop width, throwaway user, deleted afterwards): on a Sunday rest day Home showed only Cardio; after "Train as extra" on Pull and Start timer, Home showed "Pull day", the Rest day chip, the "never logged" line and Continue; Continue opened Pull on 13 Dec with its timer running.
- Not verified: phone width (the browser window would not resize); the week strip change in the browser (not checked, to avoid signing the owner out of the app while they tried it); the Sunday test on other weekdays (the clock cannot be changed here; with `travel_to` it no longer depends on it).

## 8. Every file changed (12)

App:
- `app/models/dashboard.rb`: `today_log` on a rest day is the workout trained anyway; new `today_name`; `last_log` by `today_name`.
- `app/helpers/calendar_helper.rb`: new `training_path(log)`, where a logged workout is trained.
- `app/views/pages/_today_box.html.erb`: planned-day layout and Continue for a workout trained anyway, with the Rest day chip.
- `app/views/pages/_today_popups.html.erb`: rest-day pop-ups only while the rest-day fold is shown.
- `app/views/pages/dashboard.html.erb`: passes this week's logs to the week strip.
- `app/views/splits/_week.html.erb`: a trained day off the plan opens its workout and names it.

Tests:
- `test/integration/week_moves_flow_test.rb`: rest-day Home and week strip checks, new timer-only test.
- `test/integration/cardio_flow_test.rb`: new rest-day summary line.
- `test/integration/dashboard_flow_test.rb`: new week strip label and link for a trained day off the plan.
- `test/integration/exercises_flow_test.rb`: runs on a fixed Monday.

Docs:
- `doc/rest-day-continue-button.md`: this file.
- `doc/Issues/Issues.md`: two potential issues added (section 9).

## 9. Known gaps

- Two workouts trained anyway on the same rest day: the Today box shows only the first (by id), and its Continue leads to it. The other is reached from the week strip (History's list of the day) or History. Added to "Potential issues".
- The Rest day chip under the Today box's title was not seen at phone width. Added to "Potential issues".
- The week strip shows no workout name under a trained rest day's circle (only its spoken label and tooltip name it).
- No item of `Features.md` or `Issues.md` was moved: the owner reported this issue in the session, and it was not listed in either file.
