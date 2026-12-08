# Rest timer fixes (`rest-timer-fixes`)

## Summary

This branch fixes the three issues under `### Timer` in `doc/Issues/Issues.md`:

1. **No reload.** Tapping Start or Stop on the rest timer no longer reloads the page. Each tap answers with a Turbo Stream that redraws only the timer (and, on Stop, the set that took the rest), so a weight or reps typed into Add set stays.
2. **New place, new meaning.**
   - The timer moved from beside Weight × Reps into the exercise card's header, on the right of "Today".
   - A rest is now the rest **after** a set: Stop saves it on the set just done, with no need to add the next set.
   - Past days have no rest field in Add set.
   - Existing data (the development database, the live database on deploy, and `db/seeds/data.yml`) moves each rest one set earlier, and a first set's old rest is dropped.
3. **Fields on the left.** With the timer gone from it, Add set's Weight × Reps row starts at the left.

**State:** tested (`bin/rails test`: 229 runs, 0 failures; rubocop: no offenses; brakeman: 0 warnings) and checked in headless Chrome at 390 px on today's exercise page. Not checked on a real phone.

## Timeline

1. **"Investigate the issue on Issues.md line 3 to 6 about the timer."**
   - Done read-only with the `investigate-issues` skill. It traced each issue to its cause (see "Starting point") and asked two questions.
2. **The owner's answers:**
   - "Should Stop write the rest onto the last set straight away, with no need to add the next set?" → **Yes**.
   - "After the shift, what should happen to a first set's rest?" → **"If there is a rest time set on the first set remove it."**
   - "And Yes plan all 3."
3. **Plan.** All three were planned in plan mode and the owner approved the plan. It stated one assumption, which the owner approved with it: "past workouts no need to have a timer" means Add set loses its "Rest ~min" picker on an earlier day.
4. **Build.**
   - Worktree `.claude/worktrees/rest-timer-fixes`, branch `rest-timer-fixes`, from `master` at `0dde642`. The investigation session's branch `claude/timer-issue-a3cdab` breaks the naming rule, so the work went to a new, cleanly named branch.
   - Changed: model, controller, views, JavaScript, styles, texts and tests, plus a data migration and the seed file.
5. **Migration.** Run on the shared development database, after telling the owner that `master` would then show rests one set early.
6. **Browser check.** The branch was served on port 3011 against a scratch database (`fitness_app_rest_check`) and checked in headless Chrome at 390 px.
7. **"I'll look first", then "why I cant use test@user.com credentials?"**
   - The session had set the scratch database's test user to a password the owner did not know.
   - It was set back to the usual `testuser`, in the scratch database only.
8. **"finalize the branch"**: this doc, the issue list, commit, push.

## Starting point

**Issue 1: Start and Stop reset what was typed.**
- The rest timer was a pair of `button_to` forms (`workout_sets/_rest_timer`). Each tap posted to `RestTimersController`, which redirected back to the exercise page.
- `workout_exercises/show` refreshes with `turbo_refreshes_with method: :morph`, and Idiomorph keeps only the focused field's value.
- So the redirect redrew Add set's weight, reps and tags from the last set's values, and anything typed but no longer focused was lost.

**Issue 2: where the timer sat, and which set got the rest.**
- The timer sat inside `.add-set`, beside the Weight × Reps fields, pinned right by a container query (`@container (min-width: 20rem)`).
- A rest counted as the rest *before* a set. Stop only wrote `rest_ended_at` on the logged exercise, and the box then read "Rest 2 min 15 s · goes with set 3".
- The *next* Add set copied that time onto the new set (`WorkoutSetsController#create`: `measured = entry.take_rest!; workout_set.rest_seconds ||= measured`).
- On an earlier day, Add set had a "Rest ~min" picker (`rest_minutes`, whole minutes, saved as "about").

**Issue 3: the fields were pushed right.** `.add-set`'s container query kept room on the right of Weight × Reps for the timer.

## Changes

### 1. One place that stops a rest: `WorkoutLogExercise#stop_rest!`

`app/models/workout_log_exercise.rb`:

```ruby
def stop_rest!
  return unless rest_running?
  if cardio?
    update!(rest_ended_at: Time.current)
    return
  end
  transaction do
    last_set = workout_sets.reorder(:set_number).last
    last_set&.update!(rest_seconds: (Time.current - rest_started_at).round, rest_approx: false)
    update!(rest_started_at: nil, rest_ended_at: nil)
    last_set
  end
end
```

- **A lift:** the rest goes straight onto the last set (by `set_number`), the timer's two times are cleared so it is back to Start, and the method returns that set.
- **Cardio:** its timer shares the two columns and keeps its old behaviour. Stop fills the cardio form's time, and Add saves it.
- **`take_rest!`** stays: `CardioEntriesController` still uses it.
- **Comments:** those that said "the rest before a set" now say "after". `app/models/workout_set.rb:36` reads "The rest after this set".

### 2. Turbo Stream answer: `RestTimersController`

**Before:** `create`, `update` and `destroy` each redirected to the exercise page. **Now** they call `answer`:

```ruby
def answer(rested_set = nil)
  return back if entry.cardio?

  date = text_param(:date).presence if planned
  timer = { entry:, back: planned ? { workout_exercise_id: planned.id, date: } : {} }
  respond_to do |format|
    format.turbo_stream do
      streams = [turbo_stream.replace(helpers.dom_id(entry, :rest_timer), partial: "workout_sets/rest_timer", locals: timer)]
      set = { set: rested_set, workout_exercise: planned, date: }
      streams << turbo_stream.replace(rested_set, partial: "workout_sets/set", locals: set) if rested_set
      render turbo_stream: streams
    end
    format.html { back }
  end
end
```

- **A tap on the page** (a `button_to`, which Turbo sends with the stream Accept header) replaces only:
  - the timer box, `#rest_timer_workout_log_exercise_<id>`;
  - after Stop, also the set that took the rest, `#workout_set_<id>`, so its Rest column shows the time.

  Nothing else is redrawn, so Add set keeps its values. This is the app's first Turbo Stream.
- **Still redirected (303):**
  - cardio, whose Stop must redraw its Add form with the time;
  - `rest_alert_controller.js`'s `fetch`, which sends no stream Accept header;
  - any plain HTML request.
- **`update`** is `answer(entry.stop_rest!)`. **`destroy`** ("No rest") clears the timer and answers the same way.
- **`planned`** finds the planned exercise from `workout_exercise_id`, so the redrawn timer keeps returning to the planned exercise's page with its `date`, as the first render did.

### 3. The timer in the header: views

- **`app/views/workout_exercises/show.html.erb`:**
  - The timer renders in the card header, after the "Today" `<h2>` and the date, except for cardio and a day still to come.
  - The `.add-set` wrapper is gone; the form renders on its own.
- **`app/views/workout_sets/_rest_timer.html.erb`:**
  - Whenever the exercise is logged, the box is always drawn, as `<div id="rest_timer_workout_log_exercise_<id>" class="rest-timer-slot">`, so the stream always has a target.
  - Inside it, on today's workout once the exercise has a set: Start, or the running clock with a stop square.
  - The running box carries `data-rest-running` (the rest's URL) and `data-rest-started` (ISO time).
  - The stopped "Rest 2 min 15 s · goes with set N" state is removed: the rest is on the set now.
- **`app/views/workout_sets/_set.html.erb`:** each set's `<tbody>` has `id="workout_set_<id>"`, so Stop can redraw it.
- **`app/views/workout_sets/_form.html.erb`:**
  - The `typed_rest` block (the earlier day's "Rest ~min" picker) is removed.
  - `data-rest-url` is set whenever the exercise is logged, not only while a rest runs.
  - `data-rest-started` moved off the form onto the timer box.

### 4. JavaScript: `rest_alert_controller.js`

The form is no longer redrawn when the timer starts or stops, so it cannot say whether a rest runs. `submit` now looks up the timer box:

```js
const timer = document.querySelector(`[data-rest-running="${form.dataset.restUrl}"]`)
if (!timer) return
const started = Date.parse(timer.dataset.restStarted)
```

The rest is unchanged:
- a rest of 10 minutes or less is saved without asking (a `PATCH`, now onto the set before);
- a longer one asks "Save rest" or "No rest";
- leaving the page by a link while a rest runs still asks.

The header comment is updated.

### 5. No rest field in Add set: `WorkoutSetsController`

- **`create`:** a rest still running is ended by `entry.stop_rest!` *before* the new set is built, so it lands on the set it followed. The new set never takes a rest.
- **Removed:** `rest_from_picker`, and `:rest_minutes` from the permitted params. A `rest_minutes` sent anyway is dropped by `params.expect` and changes nothing.
- **Kept:** a set's Edit still corrects its rest in the one clock box (`rest_clock`, `rest_from_clock`). That is now how a past set's rest is typed.

### 6. Styles: `app/assets/stylesheets/pages/_workout_log.scss`

- **Removed:** `.add-set` and its `@container (min-width: 20rem)` rule, `.set-field-rest`, and the `rest_minutes` width rule. Weight × Reps (`.set-fields`, already laid out from the left) now starts at the left edge. That is issue 3.
- **Added:**

  ```scss
  .rest-timer-slot { margin-left: auto; }
  .card-header .rest-timer { flex-wrap: nowrap; gap: .5rem; margin: 0; }
  .card-header .rest-button { display: inline-flex; align-items: center; gap: .25rem; height: 2.75rem; padding-left: .625rem; padding-right: .625rem; }
  .card-header .rest-clock { font-size: $fs-num; }
  ```

  The button is 44 px tall (the app's touch size), and the clock uses the type scale's `$fs-num`.
- **Kept:** the base `.rest-timer`, which the cardio timer uses.

### 7. Texts: `config/locales/workout.en.yml` and `workout.pt-BR.yml`

- **Removed:** `workout_sets.form.rest_min` ("Rest ~min") and `workout_sets.rest_timer.goes_with` ("goes with set %{number}").
- **Reworded** `rest_alert.save_detail`, which now says where the rest goes:
  - en: "Save the rest until now on your last set, or leave it without rest?"
  - pt-BR: "Salvar o descanso até agora na última série ou deixá-la sem descanso?"

### 8. Existing data

**`db/migrate/20261208120000_move_rests_to_the_set_before.rb`** (`MoveRestsToTheSetBefore`, SQL only):
- **`up`:**
  1. Each set takes the next set's `rest_seconds` and `rest_approx` (`LEAD(...) OVER (PARTITION BY workout_log_exercise_id ORDER BY set_number, id)`). The last set ends with none, and the first set's old rest is gone, as the owner asked.
  2. A lift's rest that was stopped but not yet given to a set (both times set, and the exercise has sets) is written onto its last set, then the times are cleared.
  3. A cardio timer (an exercise with no sets) is left for its Add form.
- **`down`:** the reverse shift, with `LAG`. What `up` dropped (each first set's rest, and a stopped rest placed on a set) does not come back.
- **Live:** Heroku's `release:` phase runs `db:migrate`, so the live data shifts on the first deploy after the merge.

`db/schema.rb`: only the version.

**`db/seeds/data.yml`:**
- The same shift was applied by a one-off script (not committed), and the file was written back in the dumper's own format (`SeedData::Dumper::HEADER` + `YAML.dump(SeedData::Merge.compact(...))`).
- It was not re-dumped from the migrated database: `seed:dump` merges, and `Merge` keeps the file's old `rest` when the database has none, so rests that should be gone would have stayed.
- Result: 41 rests became 40 (one first-set rest dropped). The diff touches only `rest` and `rest_approx` lines.

### 9. Docs: `CLAUDE.md`

- **"Rest timer" paragraph**, rewritten:
  - the timer sits in the card header beside "Today";
  - a tap answers with a Turbo Stream that replaces only the timer box, and on Stop that set's `<tbody>`;
  - a set's rest is the rest after it, through `stop_rest!`;
  - the `MoveRestsToTheSetBefore` migration;
  - Add set has no rest field on any day;
  - `data-rest-running` and `data-rest-started` are on the timer box.
- **Equipment paragraph:** now "Add set has the same row: Weight × Reps (a 1–99 wheel), from the left, and Add set below."

## Decisions

- **Turbo Stream, not a fetch in JavaScript, and not a turbo-frame.**
  - A stream is a few lines of Rails with no new JavaScript, and Turbo already sends `button_to` taps with the stream Accept header.
  - A `<turbo-frame>` around the timer was rejected: Stop must also redraw a set's row, which sits outside the timer.
- **The HTML redirect stays as the fallback.** Cardio's Stop must redraw its Add form with the time. `rest_alert_controller.js` uses `fetch` and only needs the request to succeed before it submits Add set.
- **Stop writes to the last set at once** (owner: "Yes"). Rejected: keeping the rest on the exercise until the next set, which was what made the "goes with set N" state necessary.
- **The first set's old rest is dropped** (owner: "If there is a rest time set on the first set remove it."). Under the new meaning, there is no set before the first one to carry it.
- **Assumption: "past workouts no need to have a timer"** is read as removing the earlier day's "Rest ~min" picker from Add set.
  - A past set's rest can still be typed in its Edit row, and the timer itself was already today only.
  - This was stated in the plan the owner approved, but not asked separately.
- **A new branch rather than renaming `claude/timer-issue-a3cdab`.** The investigation had no changes to carry, so a clean branch from `master` was simpler. The old worktree is left for the owner to remove.
- **The data migration is SQL with window functions,** not Ruby over each set, so each step is one statement on any amount of data.
- **The seed file was shifted by hand, not re-dumped** (see section 8).
- **No rest picker on Add set for today either.** Today's rest comes from the timer, and a correction goes through the set's Edit, so Add set is Weight × Reps only.

## How it works now

On today's workout, on an exercise's page (`workout_exercises#show` or `workout_log_exercises#show`):

1. Add a set. The card header shows "Today … Rest [Start]".
2. Tap Start. The header shows "Rest [■ 0:03]", counting. Only the timer box is redrawn; Add set keeps whatever was typed.
3. Tap the clock (Stop). The rest is saved on the set just done, its Rest column shows "1:42", and the header shows Start again.
4. Or tap Add set while the rest runs:
   - 10 minutes or less: the rest is saved on the set before without asking, and the new set is added with no rest.
   - Past 10 minutes: it asks "Save rest and add" or "Add without rest".
5. Leaving the page by a link while a rest runs still asks first.

On an earlier day, Add set is Weight × Reps (and tags), with no rest. A set's ⋯ → Edit corrects its rest as a clock.

Cardio is unchanged: Start cardio timer, Stop fills the form's time, Add saves the row. It still redraws the page.

**Run it:** `bin/rails db:migrate`, `bin/rails server`, then open today's workout, open an exercise and add a set.

## Tests and verification

**Run, all passing:**
- `bin/rails test`: 229 runs, 2924 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 58 files, no offenses.
- `bundle exec brakeman`: 0 warnings.

**Tests changed or added:**
- `test/integration/rest_timer_flow_test.rb`, rewritten to the new rules (the old tests asserted the rest landing on the next set, which the owner changed):
  - "Start rest, then Stop, and the rest is saved on the set just done, with no next set needed".
  - New: "Add set while a rest runs ends it on the set before, never on the new one".
  - New: "a tap on Start or Stop redraws only the timer, and Stop the set that took the rest". It asserts a `turbo-stream` answer with targets `rest_timer_workout_log_exercise_<id>` and `workout_set_<id>`, not a redirect.
  - Layout test: the timer is in `.card-header h2 + #rest_timer_…`, `.set-form[data-rest-url]` is always present, and after Stop `td.set-rest` shows "2:15" and Start is back.
  - "an earlier day's Add set has no rest: a past set's rest is typed in its Edit, and shows as about".
- `test/migrations/move_rests_to_the_set_before_test.rb` (new):
  - Rests `[60, about] [90] [120, about]` become `[90] [120, about] [none]`.
  - A stopped lift rest goes onto the last set, and a cardio timer's end is untouched.

**Development database:** the migration was run on the shared development database. Every set's `[id, rest_seconds, rest_approx]` was saved first to a scratch file (`dev_rests_backup.json`, outside the repository), for a restore if the branch is not merged.

**Browser:** headless Chrome at 390 × 844, port 3011, scratch database `fitness_app_rest_check`.
- Typed 92.5 kg × 5, then tapped Start and Stop: the fields kept 92.5 and 5, and no Turbo visit happened.
- Stop wrote 0:04 onto set 1, and Start came back.
- Start, then Add set while it ran: the rest was saved on set 1, and the new set 2 has none.
- The header reads "Today … Rest [Start]" / "Rest [■ 0:03]" on one line. No horizontal overflow, and Weight × Reps starts at the left.

**Not verified:**
- a real phone (Safari on iOS included);
- the cardio timer in a browser (its tests pass);
- an earlier day's exercise page in a browser;
- the header in Portuguese ("Hoje … Descanso [Iniciar]") at 320 px;
- the live database's migration (it runs on deploy).

## Every file changed

20 files: the 18 below, plus this doc and `doc/Issues/Issues.md`.

**Model**
- `app/models/workout_log_exercise.rb`: new `stop_rest!`, which puts a stopped lift rest onto the last set; comments now say "rest after a set".
- `app/models/workout_set.rb`: comment, "the rest after this set".

**Controllers**
- `app/controllers/rest_timers_controller.rb`: Start, Stop and No rest answer with a Turbo Stream (timer box, rested set); cardio and plain requests keep the redirect; Stop calls `stop_rest!`.
- `app/controllers/workout_sets_controller.rb`: Add set ends a running rest on the set before; `rest_minutes` and `rest_from_picker` removed.

**Views**
- `app/views/workout_exercises/show.html.erb`: the timer in the card header beside "Today"; `.add-set` wrapper removed.
- `app/views/workout_sets/_rest_timer.html.erb`: an always-present `#rest_timer_…` box; Start or running only; `data-rest-started` on the running box.
- `app/views/workout_sets/_set.html.erb`: `<tbody id="workout_set_<id>">` for the stream.
- `app/views/workout_sets/_form.html.erb`: the earlier day's rest picker removed; `data-rest-url` whenever the exercise is logged.

**JavaScript**
- `app/javascript/controllers/rest_alert_controller.js`: reads whether a rest runs from the timer box, not the form.

**Styles**
- `app/assets/stylesheets/pages/_workout_log.scss`: `.add-set`, its container query and the rest field's rules removed; header timer rules added.

**Texts**
- `config/locales/workout.en.yml`: `rest_min` and `goes_with` removed; `save_detail` reworded.
- `config/locales/workout.pt-BR.yml`: the same in Portuguese.

**Data**
- `db/migrate/20261208120000_move_rests_to_the_set_before.rb`: new; shifts each rest one set up, drops first-set rests, places stopped rests.
- `db/schema.rb`: schema version.
- `db/seeds/data.yml`: the same shift on the seed data (41 → 40 rests).

**Tests**
- `test/integration/rest_timer_flow_test.rb`: rewritten for the new rules; stream and Add-set-while-running tests added.
- `test/migrations/move_rests_to_the_set_before_test.rb`: new; the migration's shift and stopped-rest placement.

**Docs**
- `CLAUDE.md`: the Rest timer and Equipment paragraphs.
- `doc/rest-timer-fixes.md`: this file.
- `doc/Issues/Issues.md`: Timer moved to resolved; potential issues recorded.

## Known gaps

- **`master` on the development database.** That database is already migrated. Until this branch is merged, `master` shows each rest one set early, and its next Add set after a Stop would copy no rest (the timer was cleared).
- **The migration is one-way for dropped data.** `down` moves rests back, but each first set's old rest, and any stopped rest placed on a set, are not restored.
- **A seed dump before deploy.** A `seed:dump` of the live database (`DATABASE_URL=... SEED_USER=...`) taken *before* this branch is deployed would merge the old, unshifted rests back into `db/seeds/data.yml`.
- **Not tried on a real phone:** the header timer beside "Today" and its button size, the Turbo Stream taps (cardio still redirects), and Portuguese at 320 px.
- **Old "Rest timer edges" still stand:** "Save rest" counts the time spent setting up the next set as rest, and leaving by the browser's back button does not ask.
- **One Issues.md item is now out of date.** The potential issue "The set table on a 320px phone and on a wide screen" says Add set on an earlier day puts its rest on a second line; there is no such rest now. It was left as written, since this step may only move items.
- **Leftover worktree.** The old investigation worktree `.claude/worktrees/timer-issue-a3cdab` (branch `claude/timer-issue-a3cdab`, no changes) is still there for the owner to remove.

### Issues.md

- **Moved to "Issues resolved":**
  - `### Timer` (all three items);
  - the potential issue "The rest timer beside Reps not seen on a real phone" (the container query and that placement are gone).
- **Potential issues added** (under `## Exercise page`):
  - "Rests shift once, on the first deploy";
  - "The rest timer in the header not seen on a real phone".
