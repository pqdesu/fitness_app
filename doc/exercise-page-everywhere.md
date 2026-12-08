# One exercise page for every exercise in a workout

Branch: `exercise-page-everywhere` (from `master` at `45bc48a`). Issue: `doc/Issues/Issues.md` → `### Workout` (two bullets, with screenshots `doc/Features/Pics/Screenshot 2026-12-08 142939.png`, `…142944.png`, `…142949.png`).

## 1. Summary

Every exercise of a workout now opens the same exercise page, whether it was planned on the split or added while training, and the folding "retractable" cards of the logged workout page are gone. The logged workout page is now a plain list of exercises; each row opens its exercise page, where its sets, note and equipment are edited. Home's Today box lists its exercises as links to the same pages.

State: finished and tested. 225 tests (2904 assertions) pass; `rubocop`, `brakeman` and `bundler-audit` are clean. The flow was also looked at in headless Chrome at 390 px (not on a real phone). It is not merged.

## 2. Timeline

1. **"Check the issue on Issues.md for ###Workout. Investigate it, find root cause and plan a fix."** Used the `investigate-issues` skill: read the issue and the three screenshots, traced both complaints to one cause (section 3), and reported it with a fix plan. Changed nothing.
2. **"Both pages yes. Also don't forget I want this change everywhere where there is a workout and exercise. So basically flow is home page -> start workout -> move exercise -> press on exercise -> go to exercise page."** Widened the plan from the workout day page to every page that lists a workout's exercises: the workout day, the logged workout (History, Recent workouts, the calendar) and the Today box.
3. **"Also use opusplan and plan this before any changes."** `opusplan` is not in the app's model picker, so the plan was made in plan mode on Opus (written to a plan file and approved), and the work was then switched to Sonnet.
4. **Build.** New worktree `exercise-page-everywhere` from `master`; new tests first (red), then the code, then the old tests that checked the folding page were retargeted, then CLAUDE.md, then a real-browser check, which found one more gap (the highlighted bottom tab), fixed with a test.
5. **"tell me the server I want to check it."** Started the branch on `http://127.0.0.1:3001` against the shared dev database (read only).
6. **"finalize this branch."** This document, the issue list update, the commit, the push.

## 3. Starting point

The exercise page (`workout_exercises#show`) exists only for a planned exercise (`WorkoutExercise`). An exercise added while training is only a logged exercise (`WorkoutLogExercise`), which had `edit`, `update` and `destroy` but no `show`. So:

- A planned row on a workout day linked to the exercise page; an added row linked to `workout_log_path(…, anchor: "entry-<id>")`, the logged workout page with folding cards and an Add set form in each card.
- Six places sent the user back to that folding page after a change on an added exercise (`WorkoutSetsController#create` and `#page_of`, `RestTimersController#back`, `CardioEntriesController#create` and `#page_of`, `WorkoutLogExercisesController#update`).
- An added exercise was edited on a separate Edit page (`workout_log_exercises/edit`) that repeated the sets, equipment and note.

The owner's goals: one page per exercise, the same whichever way it got in; no retractable pages; the workout page a list; Home → Start workout → tap an exercise → its exercise page.

## 4. Changes

### 4.1 One template, two doors
- `config/routes.rb`: `resources :workout_log_exercises, only: [:edit, :update, :destroy]` → `only: [:show, :update, :destroy]`.
- `WorkoutLogExercisesController#show` (new): sets `@log`, `@workout_day`, `@date` (the log's date), `@sets`, and for a lift `@previous` and `@last_set`, for cardio `@cardio_entries` and `@last_cardio`, then `render "workout_exercises/show"`. `#edit` and `workout_log_exercises/edit.html.erb` are deleted.
- `workout_exercises/show.html.erb` now works for both: `lift = @workout_exercise || @entry`. Name, equipment chip, edit pencil, set and cardio forms, rest timer and equipment form all read `lift`. Things that only exist for a planned exercise (the rest and cardio timers' `back:` and the note form's `workout_exercise_id`) are only passed when `@workout_exercise` is set. `back_to` is the workout day for a planned exercise; for an added one it is Home's logged workout (`from=dashboard`), its day, or the logged workout.
- The partials it uses (`workout_sets/_form`, `_table`, `_rest_timer`, `cardio_entries/_form`, `_timer`, `_table`) already accepted a logged exercise, because the folding cards passed one, so they did not change.

### 4.2 Returning to the exercise page
- `ApplicationController#entry_page(entry)` (new): `workout_log_exercise_path(entry, from: …)`, keeping `from=dashboard` the way `workout_log_page` does (also from the referer).
- The six fallbacks above now use it instead of `workout_log_page(…, anchor: "entry-…")`.
- `WorkoutLogExercisesController#update` saves the note or the equipment and returns to the exercise page (to the planned page when it was sent from there). Messages: a note keeps "Note saved." / "Note not saved: …"; equipment says "<name> updated." or the new "<name> not updated: <error>." (added in `flash.en.yml` and `flash.pt-BR.yml`). It used to re-render the Edit page with a 422 on error.

### 4.3 Lists
- `workout_log_exercises/_row.html.erb` (new): one row link to an exercise's page: name, equipment chip (cardio keeps plain text), Unilateral chip, an "Added to this workout" note on the workout day, the done chip or "No sets" / "No time yet", and the exercise's note. Used by the workout day (replacing the inline markup of added rows) and the logged workout.
- `workout_logs/show.html.erb`: the left column is one "Exercises · n" card of `ul.list-rows` rows (sortable, `id="entry-<id>"`, drag handle, row, ⋯ menu with Edit exercise, Move up, Move down, Remove). Removed: the folds, the add-set and cardio forms, the rest and cardio timers, the paused-rest alert, and the Cardio workout's "opens its first exercise" rule. Kept: the workout timer, the timer alert, Still to do, Add exercise, Details, Delete workout.
- `pages/_lifts.html.erb` (Today box, today's and last time's lifts): each row is a link to `workout_log_exercise_path(lift, from: "dashboard")` with a chevron.
- `ApplicationHelper#todays_workout_page?` also knows `workout_log_exercises#show`, so an added exercise of today's workout lights the Home tab like a planned one (History for an earlier workout).
- `pages/_workout_log.scss`: dropped `.entry-card` and `.entry-list + .card` (nothing uses them); `.entry-meta` stays (the split page uses it); `.entry-note` stays.

### 4.4 Texts
- `workout.{en,pt-BR}.yml`: removed `workout_log_exercises.edit.*`; added `workout_log_exercises.row.*` (added, unilateral, no_sets, no_time); in `workout_logs.show` removed `unilateral`, `top`, `edit`, `sets_of` and added `exercises`.
- `plan.{en,pt-BR}.yml`: removed `workout_days.show.{added,unilateral,no_time,no_sets}`, now in the row partial.

### 4.5 CLAUDE.md
New product rule ("Every exercise of a workout opens the one exercise page …") and corrected code-map lines: the extra entry's link, `entry_page` and the Home-kept back, the set table and form, the lists that no longer fold, and the Cardio workout.

## 5. Decisions

- **Reuse the planned exercise's template instead of a second page.** One template is what "1 page per exercise so it is easier to maintain" asks for. Rejected: a separate `workout_log_exercises/show` template, which would have been a copy to keep in step.
- **The exercise page of an added exercise is `/workout_log_exercises/:id`, not a planned-style address.** An added exercise has no `WorkoutExercise`, so there is nothing to put in `/workout_exercises/:id`. Rejected: creating a hidden planned exercise for it, which would put it on the plan (the owner's rule: "Removing an exercise from a workout keeps it on the plan if it was planned; if not, it is gone").
- **The Edit page is removed, not kept beside the exercise page.** It repeated the sets, equipment and note. Assumption: nobody needs the old address. Old links to `/workout_log_exercises/:id/edit` now answer 404.
- **List rows are lean** (done chip, equipment, note), not the old card header with the "Top" set, so planned and added rows look the same wherever they sit. The top set is on the exercise page and in the Today box.
- **Planned-exercise pages keep their own address and behaviour.** Equipment saved there still follows onto the day's entry; equipment saved on an added exercise's page changes only that entry.
- **Date passed to the add-set form is harmless.** The form's action carries `?date=<log date>` on an added exercise's page; the controller ignores it for logged exercises. Kept to avoid forking the form partial.
- **`opusplan` is not offered by the app's model picker.** Planned on Opus, built on Sonnet (assumption: that is what `opusplan` does).
- **Scratch database for the browser check.** The shared dev database has the owner's data, so the phone check ran against a throwaway `fitness_check` database (created, used and dropped), never the dev one.

## 6. How it works now

- Home → **Start workout** → open the day → **Add exercise** (or drag one from Still to do) → tap its row → the exercise page: Today's sets and the Add set form, rest timer, tags, the note once it has a set, and the folded Equipment row. Back returns to the workout.
- A logged workout (History, Recent workouts, the calendar, "Last time") is a list; each row opens its exercise page; the ⋯ menu moves or removes it; rows drag to reorder.
- Cardio exercises, added or planned, open a page with the cardio timer and form.
- Saving a set, a note or the equipment, starting or stopping the rest timer, or adding a cardio row comes back to that exercise page, with `?from=dashboard` kept when the workout was opened from Home.
- To try it: `bin/rails server -p 3001` in the worktree, or after merging, in the main folder.

## 7. Tests and verification

- `bin/rails test`: **225 runs, 2904 assertions, 0 failures, 0 errors.** `bundle exec rubocop`: no offenses (58 files). `bundle exec brakeman`: 0 warnings. `bundler-audit`: no vulnerabilities.
- New tests (all in `test/integration/workout_page_flow_test.rb`, written first and seen failing before the code): an added exercise opens and saves back to its own page (set, rest, note, set edit and delete); Home kept as the way back; an added cardio exercise's rows; a logged workout is a list of row links; the Edit page is gone (404); the Today box lifts link to their pages; the bottom tab (Home for today, History for earlier).
- Old tests retargeted (their assertions kept, only the target changed from the folding card or Edit page to the row or exercise page): in `logging_flow`, `cardio_flow`, `rest_timer_flow`, `reorder_flow`, `navigation_flow`, `dashboard_flow`, `design_polish_flow` (one test renamed), `set_tags_flow`, `accounts_flow` and `language_flow`. The "fold toggle" test lost its toggle half (the toggle no longer exists) and kept the picker search half.
- Real browser: headless Chrome (Chrome for Testing 158) at 390×844 against a scratch database with one planned and one added exercise: the workout day, tapping the added row (landed on `/workout_log_exercises/54`), the logged workout list and Home all rendered with no horizontal overflow. The exercise page of the added exercise matched the planned one's layout in the owner's screenshot.
- **Not verified:** a real phone (touch, the ⋯ menu inside list rows, drag and drop on the new list); Portuguese on the new pages beyond the tests' key checks; the Today box rows with a very long exercise name; the owner's own dev data.

## 8. Every file changed (34)

**Docs (3)**
- `CLAUDE.md`: new rule; code-map lines for the one exercise page, `entry_page`, lists instead of folding cards, the Cardio workout.
- `doc/exercise-page-everywhere.md`: this file.
- `doc/Issues/Issues.md`: the `### Workout` issue moved to resolved; potential issues from this branch added.

**Routes and controllers (6)**
- `config/routes.rb`: `show` replaces `edit` on `workout_log_exercises`.
- `app/controllers/application_controller.rb`: `entry_page`.
- `app/controllers/workout_log_exercises_controller.rb`: `show` added, `edit` removed, `update` returns to the exercise page.
- `app/controllers/workout_sets_controller.rb`: sets return to the exercise page.
- `app/controllers/rest_timers_controller.rb`: the rest timer returns to the exercise page.
- `app/controllers/cardio_entries_controller.rb`: cardio rows return to the exercise page.

**Helper (1)**
- `app/helpers/application_helper.rb`: `todays_workout_page?` knows the new page.

**Views and styles (7)**
- `app/views/workout_exercises/show.html.erb`: serves planned and added exercises.
- `app/views/workout_log_exercises/_row.html.erb` (new): the shared row.
- `app/views/workout_log_exercises/edit.html.erb` (deleted).
- `app/views/workout_logs/show.html.erb`: the logged workout is a list.
- `app/views/workout_days/show.html.erb`: added rows use the shared row.
- `app/views/pages/_lifts.html.erb`: Today box rows are links.
- `app/assets/stylesheets/pages/_workout_log.scss`: unused card rules removed.

**Texts (6)**
- `config/locales/flash.en.yml`, `flash.pt-BR.yml`: `not_updated`.
- `config/locales/plan.en.yml`, `plan.pt-BR.yml`: unused workout day keys removed.
- `config/locales/workout.en.yml`, `workout.pt-BR.yml`: row keys, list heading, unused keys removed.

**Tests (11)**
- `test/integration/workout_page_flow_test.rb`: 7 new tests.
- `accounts_flow_test.rb`, `cardio_flow_test.rb`, `dashboard_flow_test.rb`, `design_polish_flow_test.rb`, `language_flow_test.rb`, `logging_flow_test.rb`, `navigation_flow_test.rb`, `reorder_flow_test.rb`, `rest_timer_flow_test.rb`, `set_tags_flow_test.rb`: retargeted to the exercise page and the list.

## 9. Known gaps

- The logged workout's rows no longer show the top set; the old card header did. Deliberate (section 5), but a visible change.
- An added cardio exercise's form is pre-filled only from that day's rows; a planned one looks back across its whole history. A lift's form pre-fills from its last earlier session (`WorkoutLogExercise.previous_for`), a planned one from its last logged set of any date.
- Old bookmarks to `/workout_log_exercises/:id/edit` now give a 404.
- Not tried on a real phone, and drag and drop on the new list not tried on touch (see section 7).
- `doc/Prompt/project-context.md` was not updated: it does not describe the folding cards, so no line there contradicts this change.
- Items moved: `doc/Issues/Issues.md` → `### Workout` (both bullets) moved to resolved; `doc/Features/Features.md` has no item this branch finishes and was not changed. Potential issues added under `## Workout page` in `doc/Issues/Issues.md`: the phone check, the bookmark 404, the pre-fill difference, the lean rows.
