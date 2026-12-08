# equipment-for-the-day

## Summary

Changing a lift's equipment during a workout now changes **that day only**. Before, on a planned exercise's page (opened from a workout day: Start workout / Continue), "Save equipment" changed the **plan** as well, so every later week started with the new equipment. Now that page saves only on that day's logged exercise, and the plan keeps its own. The only way to change a plan's equipment is **Edit exercise** (the pencil), which changes the exercise and every plan of the user that has it. That part is unchanged.

State: all 230 tests pass, rubocop and brakeman are clean, and the change was checked in Chrome at 390px as test@user.com. It was not seen on a real phone.

This branch also closes the open "Exercises" issue in `doc/Issues/Issues.md`.

## Timeline

1. **"Check the issue on Issue.md for ### Exercise if it is still relevant. From the data of test@user.com it does not seem so."**
   - The issue was investigated with the `investigate-issues` skill, read-only, against master at `81ec971`.
   - Finding: three pages save equipment, each to a different place:
     - Edit exercise saves on the exercise and the user's own plans (global, as the issue asks).
     - An exercise added while training saves on its own logged exercise only (as the issue asks).
     - A planned exercise's page saves on the **plan** and on that day's logged exercise, which is not what the issue asks.
   - test@user.com's data looked fine because logged workouts kept their own equipment. For example, the Lat pulldown on 4 Dec was logged on an MTorture machine while its plan says Life Fitness. Only the plan was being overwritten.
2. **"No, close the issue."** The issue was moved under "Issues resolved" with a note, and the session branch `claude/peaceful-noyce-e0e8c7` was renamed `close-exercises-issue`.
3. **"So just to be sure if I add a exercise that was already planned but change the equipment it will save for that day only right?"** The answer was no. It depends on the page:
   - From the workout day's page, the plan changes too.
   - From History's logged workout or Home's Today box, only that day changes.
4. **"I want to avoid this. I want to only change the equipment globally only when I change on the split pages but for during the workout day I want to only change for the day."**
   - Planned in plan mode. Two questions were asked:
     - **No sets yet:** when the exercise has nothing logged that day, should saving equipment log the workout? Owner: "Save it, log workout".
     - **Split page:** should it get its own equipment editor? Owner: "Edit exercise only". The split page has no editor today, and none was added.
   - The branch was renamed `equipment-for-the-day`, the change was built and tested, and the docs were updated.
5. **"Finalize it."** This doc, the commit, the push and the pull request.

## Starting point

`WorkoutExercisesController#update` (the planned exercise page's "Save equipment") was:

```ruby
if @workout_exercise.update(equipment_params)                 # the plan row: every later week
  @workout_exercise.entry_on(date)&.update(equipment_params)  # that day's entry, only if it existed
```

So a machine changed during Monday's workout was on the plan from then on. Other effects of the same code:
- **Nothing logged yet:** if the exercise had nothing logged that day, only the plan changed. The first set's entry then copied it from the plan (`copy_from_plan`), so the day looked right but the plan had changed too.
- **Header chip:** the page's header chip and Equipment card read the plan row (`lift = @workout_exercise`), not the day's entry.
- **Workout day rows:** a workout day's rows (`_planned_exercise`) showed the plan's equipment even for exercises already in the workout.
- **Future days:** a day still to come showed the Equipment card, and saving there changed the plan.

## Changes

### 1. `WorkoutExercisesController#update`: the day's entry only

```ruby
def update
  date = logging_date(@workout_exercise.workout_day)
  entry = nil
  saved = WorkoutLog.transaction do
    entry = @workout_exercise.entry_on!(date)
    entry.update(equipment_params) || raise(ActiveRecord::Rollback) # a refused save logs nothing
  end
  equipment_saved(date, saved ? nil : entry)
rescue ActiveRecord::RecordInvalid => e # a day still to come cannot be logged
  equipment_saved(date, e.record)
end
```

- **`entry_on!`:** `WorkoutExercise#entry_on!` already existed; it is what Add set uses. It finds or creates that date's session of the workout and this exercise's entry in it. The new entry starts from the plan (`copy_from_plan`), and the submitted fields then overwrite it.
- **Plan row:** `@workout_exercise` is no longer updated.
- **Refused save:** if the save is refused (for example a brand over 60 characters), the transaction rolls back. So a refused save never leaves an empty logged workout behind.
- **Future date:** `WorkoutLog` refuses a future date (`errors.add(:date, :in_future)`), so `create!` raises `RecordInvalid`. That is rescued into the same "Equipment not saved: …" alert.
- **Messages:** the new private helper `equipment_saved` does the redirect and the message. It is shared by both outcomes and keeps rubocop's line length. It reuses the existing `flash.workout_exercises.update.saved` / `not_saved` texts, so no new translations were needed.
- **Unchanged:** the route, params key (`workout_exercise[...]`) and redirect target are the same as before.

### 2. `workout_exercises/show.html.erb`: show and edit the day's equipment

- The header chip and the Equipment card's summary read `@entry || lift`. On a planned exercise's page that is the day's entry when there is one, otherwise the plan, which is what a new entry will start from.
- The form is `form_with model: @entry || lift, scope: lift.model_name.param_key, …`:
  - The pills are pre-filled from the day's entry.
  - The planned page still sends `workout_exercise[...]` to its own route.
  - An added exercise's page is unchanged: there `lift` is the entry and the key is `workout_log_exercise`.
- The Equipment card is hidden on a day still to come (`unless cardio || upcoming`). Nothing can be logged on that day, and before this change saving there changed the plan.

### 3. `workout_days/_planned_exercise.html.erb`: the row shows the day's equipment

`equipment_chip(entry || we)`. A planned exercise already in the workout ("In this workout") shows what was used that day. A "Still to do" row has no entry, so it shows the plan.

### 4. Tests

The owner's request replaced the old behaviour, so the assertions that the plan changes were rewritten to say the plan stays. The form checks themselves (pills, folding, Not set clearing everything, free weights clearing machine details) are unchanged; they now read the day's entry:
- **`equipment_flow_test.rb` "a lift's equipment is picked from the catalogue…":**
  - It reads `today = -> { planned.entry_on(Date.current) }` instead of `planned.reload`.
  - The old check "the first set's entry takes the plan's equipment" became "the first set joins that lift and keeps its equipment; the plan keeps its own" (`assert_nil planned.reload.equipment`).
- **`equipment_flow_test.rb` "a new exercise sets the equipment…":**
  - The day's lift gets Free weights, while the plan and the exercise keep "Plate loaded Pec Deck · MTorture".
  - The lookup of the entry in another split's workout now goes through that workout (`other.log_on(Date.current)`), because the patch now creates a second entry of the same exercise that day.
- **`equipment_flow_test.rb` "a free weight lift also picks the machine it is done on…":** it reads the day's entry.
- **`logging_flow_test.rb` "opening an exercise and adding sets":** the entry gets "Machine · Acme", and the plan stays without equipment.
- **New test in `equipment_flow_test.rb`**, "equipment changed on a workout day's exercise stays on that day, and logs the workout if it had nothing":
  1. An invalid brand logs nothing.
  2. With no sets yet, the save logs the workout with this exercise on the new equipment, and the plan keeps Bull.
  3. The page's chip and summary, the workout day's row and the split page each show the right one.
  4. Last week's page shows the plan's equipment.
  5. Tomorrow's page has no `#equipment-form`, a patch for tomorrow is refused, nothing is logged, and the plan is untouched.

### 5. Docs

- **`CLAUDE.md`:**
  - A new product rule: equipment changed on a workout's exercise page is that day's only, and the plan changes only through Edit exercise.
  - The Equipment line of the code map: the exercise page shows and saves the day's lift through `entry_on!`, and a workout day's row shows its entry's equipment.
- **`doc/Issues/Issues.md`:** see below.

## Decisions

- **The day only, never the plan** (owner). Alternative rejected: keep updating the plan from the workout, the earlier answer "No, close the issue", which the owner reversed once they saw how it worked.
- **Nothing logged yet:** saving logs the workout with that exercise (owner: "Save it, log workout"). Alternative rejected: show the Equipment card only once the exercise has a set, as the Note card does. That would have made the first set use the plan's equipment and need a fix afterwards.
- **No equipment editor on the split page** (owner: "Edit exercise only"). The owner's words "only when I change on the split pages" are met by Edit exercise, which the split page's workout days reach through the pencil and which changes the exercise and every plan of the user with it.
- **One route for the planned page:** the same `PATCH /workout_exercises/:id`, now writing to the entry. Alternative rejected: post to `workout_log_exercises#update` when an entry exists, as the Note does. That would be two paths for one form, and the no-entry case would still need this action.
- **A refused save logs nothing** (transaction and rollback). Assumption: a failed attempt should not leave an empty workout in History.
- **No Equipment card on a day still to come.** Saving there could not be logged (`WorkoutLog` refuses a future date). Assumption: a card that always fails is worse than none.

## How it works now

| Where the equipment is changed | What changes |
|---|---|
| Edit exercise (the pencil) | The exercise, and every one of the user's plans with it. Logged workouts keep theirs. |
| A planned exercise's page, opened from a workout day | That day's logged exercise only. If there is none, the workout is logged with this exercise. |
| An exercise added while training, or any exercise opened from History or Home's Today box | That logged exercise only |
| A planned exercise's page for a day still to come | Nothing: there is no Equipment card |

To try it: run `bin/rails server`, sign in, then Home → Start workout → tap a planned exercise → Equipment → change it → Save equipment. The workout day's row and the page show the new equipment. The split page and the same exercise next week show the plan's.

## Tests and verification

- `bin/rails test`: 230 runs, 2950 assertions, 0 failures.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- **Chrome at 390px**, a server from the worktree on port 3007, as test@user.com:
  1. On the Lower workout's Squat (plan "Plate loaded Hack squat · Bull", nothing logged today), the brand was changed to Life Fitness and saved. The page showed "Equipment saved." and the chip and summary read "Plate loaded Hack squat · Life Fitness".
  2. The workout day's row showed Life Fitness.
  3. The split page and Squat's page for 10 and 15 Dec showed Bull, and those two pages had no Equipment card.
  4. The browser tool's taps and typing did not reach the page, so the field was filled and Save pressed by a script. The real form was submitted.
  5. The empty Lower workout this check logged for 8 Dec in the shared development database was deleted afterwards.
- **Not verified:**
  - on a real phone;
  - the paused-timer case (see Known gaps);
  - a planned exercise of another split that joins the same session (the entry is found by `entry_in`, the same as Add set).

## Every file changed (8)

- **App:**
  - `app/controllers/workout_exercises_controller.rb`: `update` saves on that day's entry through `entry_on!`, in a transaction; new `equipment_saved` helper.
  - `app/views/workout_exercises/show.html.erb`: the chip, summary and form read the day's entry; no Equipment card on a day still to come.
  - `app/views/workout_days/_planned_exercise.html.erb`: the row chip shows the day's entry's equipment.
- **Tests:**
  - `test/integration/equipment_flow_test.rb`: three tests read the day's lift and the plan stays; one new test.
  - `test/integration/logging_flow_test.rb`: the entry changes, and the plan stays.
- **Docs:**
  - `CLAUDE.md`: a new product rule and the equipment code-map line.
  - `doc/Issues/Issues.md`: the Exercises issue moved to resolved; a new potential issue.
  - `doc/equipment-for-the-day.md`: this doc.

## Issues.md

- **Moved to "Issues resolved (DONE)" → Exercise page:** "Exercises" (equipment global from Edit exercise, the day only from a workout), with a note of the fix.
- **Added to "Potential issues" → Exercise page:** "Saving equipment while the timer is paused does not ask".

`doc/Features/Features.md` was not touched: no feature item matches this branch.

## Known gaps

- **Paused timer:** Save equipment on a planned exercise with nothing logged adds that exercise to the workout, but the button is not behind the paused-timer alert (`data-alert-when-paused="add"`). A paused workout timer stays paused without asking.
- **Old plans:** plans already changed by the old behaviour keep that equipment. test@user.com's Squat, Romanian deadlift and Calf raise have equipment on their plan rows but none on the exercise. Nothing was migrated; Edit exercise resets them if wanted.
- **Not tried on a real phone.**
