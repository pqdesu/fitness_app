# equipment-paused-alert

## 1. Summary

While the workout timer is paused, Save equipment on an exercise's page now asks "Keep paused / Resume" first when saving would add the exercise to the workout. This is the same question Add set, the picker and the log page's Add already ask. If the exercise is already in the workout, saving its equipment adds nothing, so it saves without asking.

- `bin/rails test`: 235 runs, 2995 assertions, 0 failures (1 new test). Rubocop and brakeman are clean.
- Checked in Chrome at 390px and 320px. The owner then tried it on the worktree server.

## 2. Timeline

1. The owner asked to see the plan for fix 5 of the 16 audit issues, "Saving equipment while the timer is paused does not ask".
2. The owner asked to plan it in plan mode and to check that ECC (the Everything Claude Code plugin) was installed. It wasn't at first. The owner installed it (v2.2.3) and asked to use it. The plugin was installed after the session started, so its skills and agents did not load in this session. Its `/plan` layout and its Ruby testing rule (regression test before the fix) were read from the plugin's files and followed.
3. Plan mode: one form attribute and one regression test. The owner approved it.
4. The test was written first and failed for the expected reason. Then came the view change. Tests, rubocop, brakeman and the Chrome check followed.
5. The owner tried it on port 3001 and asked to finalize it and move on to the next issue.

## 3. Starting point

The exercise page (`app/views/workout_exercises/show.html.erb`) is shared by a planned exercise (`workout_exercises#show`) and an added one (`workout_log_exercises#show`). It has a folded Equipment card whose form saves that day's equipment:

```erb
<%= form_with model: @entry || lift, scope: lift.model_name.param_key,
      url: (@workout_exercise ? workout_exercise_path(@workout_exercise, date: @date) : workout_log_exercise_path(@entry)),
      class: "inline-form mt-3" do |f| %>
```

On a planned exercise with nothing logged that day (`@entry` is nil), saving goes to `WorkoutExercisesController#update`, which calls `@workout_exercise.entry_on!(date)`. That call creates the exercise's entry in the day's workout, and the workout itself if needed. So Save equipment **adds the exercise to the workout**.

The paused-timer alert (`workout_logs/_timer_alert`, `timer_alert_controller.js`) is already on this page. `WorkoutExercisesController#show` gives it the day's log even before the exercise has an entry (`@log = @entry&.workout_log || @workout_day.log_on(@date)`). Its submit listener holds only forms that match `[data-alert-when-paused='add']`. The equipment form had no such mark, so while the timer was paused the exercise joined the workout without the question, and the timer stayed paused.

## 4. Changes

### `app/views/workout_exercises/show.html.erb`

The equipment `form_with` gets the mark only when saving adds the exercise:

```erb
<%= form_with model: @entry || lift, …, class: "inline-form mt-3",
              data: { alert_when_paused: ("add" if @workout_exercise && !@entry) } do |f| %>
```

A `nil` value renders no attribute, so in every other case the form is as it was. One line was added to the comment above the form, saying why.

### `test/integration/timer_flow_test.rb`

New test, "while paused, saving equipment asks only when it adds the exercise to the workout":
- It starts and pauses the workout timer, then opens the planned exercise's page. The equipment form carries `data-alert-when-paused='add'`.
- It adds a set, so the exercise is now in the workout, and opens the page again. The equipment form is still there, with no `data-alert-when-paused` attribute.

The test was run before the view change and failed on the first assertion ("found 0"). The existing tests are unchanged.

## 5. Decisions

- **Ask only when the save adds the exercise.** The alert's question is "you are adding to a paused workout: keep it paused or resume?". If the exercise is already in the workout (planned with an entry, or added while training), saving equipment adds nothing, and asking would be an extra tap with no purpose. The rejected alternative was to always mark the form.
- **Mark the form, not the button.** The controller's `click` path matches only `button[data-alert-when-paused='add']`, but `f.submit` is an `<input type="submit">`. The `submit` path matches the form, and the cardio form and Add set form use it the same way (`cardio_entries/_form`, `workout_sets/_form`). The JavaScript is unchanged.
- **No controller change.** The alert was already rendered with the right log. Only the mark was missing.

## 6. How it works now

When the workout timer is paused, on today's (or a past day's) exercise page:
- **A planned exercise not yet in the workout:** Save equipment opens "Your timer is paused".
  - **Keep paused** saves the equipment and adds the exercise. The timer stays paused.
  - **Resume** resumes the timer (`POST /workout_logs/:id/timer`), then saves.
  - Closing the box saves nothing.
- **An exercise already in the workout:** Save equipment saves at once.
- **Timer running, idle, or no workout yet:** unchanged. The alert asks only while paused and is drawn only once the workout has a timer.

To try it: start today's workout timer and pause it, then open an exercise from "Still to do". Open Equipment, then tap Save equipment.

## 7. Tests and verification

- `bin/rails test`: 235 runs, 2995 assertions, 0 failures.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: 0 warnings.

In Chrome, with the server from the worktree on port 3001, signed in as the seeded test user, on today's Lower workout. The page was in a 390px frame, then a 320px one, sized from script because the content security policy blocks inline `style=`:
- Timer started, then paused.
- **Squat** (not in the workout): Save equipment opened the box. Keep paused saved it ("Equipment saved."), Squat joined the workout and the timer stayed paused. The form then had no mark.
- **Squat again:** it saved without asking.
- **Romanian deadlift:** closing the box sent nothing (no request in the server log). Then Resume: the server log shows `POST /workout_logs/11/timer` followed by `PATCH /workout_exercises/36`. The timer ran (`paused_at` empty) and the exercise joined the workout.
- **Hip Thrust at 320px:** the box opens and fits. It was closed without saving.

Not verified: the mouse clicks of the browser tool did not land inside the phone-width frame on this screen. So Save equipment and the box's buttons were pressed from JavaScript (`.click()`), which fires the same submit and click events a tap does. A real tap on a phone was left to the owner, who tried it on port 3001.

## 8. Every file changed (4)

- `app/views/workout_exercises/show.html.erb`: the equipment form carries `data-alert-when-paused="add"` when saving adds the exercise.
- `test/integration/timer_flow_test.rb`: one test.
- `doc/Issues/Issues.md`: the issue moved to "Issues resolved".
- `doc/equipment-paused-alert.md`: this document.

## 9. Known gaps

None from this change. No potential issue was added.

Items moved in `doc/Issues/Issues.md`: "Saving equipment while the timer is paused does not ask" (Potential issues, Home page) moved to "Issues resolved", Exercise page.

The browser check left a workout in the shared development database: the test user's Lower on Wed 9 Dec 2026, with Squat and Romanian deadlift and no sets, and its timer paused.
