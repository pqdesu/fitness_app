# Workout page fixes

## 1. Summary

This branch fixes all seven issues listed under "Workout page" in `doc/Issues/Issues.md`:

1. The "Add exercises" pop-up's **Create** button was white and did not read as a button. It is now a blue button at the foot of the pop-up.
2. **Home** said "Start workout" while today's workout had its timer running with nothing recorded yet. It now says "Continue" as soon as the workout is logged (an exercise added or the timer started).
3. **Add selected** was always a large blue button. The pop-up's foot now shows Create, and switches to Add selected only while an exercise is ticked.
4. and 5. **Set tags and equipment were missing** on the deployed app because the catalogue was only ever created by `db:seed`, which never runs on Heroku. The standard catalogue (shared exercises, equipment and set tags, with the owner's new names) now lives in `db/seeds/standard.rb`. A new `bin/rails seed:standard` runs it on every Heroku deploy.
6. and 7. **An exercise's unilateral setting can now be changed from the workout.** The exercise edit page is linked from the rows added while training, from the exercise page and from a logged workout's ⋯ menu, and saving returns to that page. "Unilateral" is shown as a pill.

State: the whole test suite passes (209 runs, 0 failures), rubocop reports no offenses, and brakeman reports no warnings. The pages were checked at 390 px in headless Chrome against a throwaway database. Not tried on Heroku itself or on a real phone.

## 2. Timeline

1. **"Investigate the issues on the Issues.md Line 10 ### Workout page"** (with the `investigate-issues` skill). I read the section from `master` (the checkout was on `master`'s commit, `bfdb14b`) and traced each of the seven issues to its cause, without changing anything:
   - Create was `btn btn-light` (white on the white modal).
   - Home's button tested `today_summary.exercises.positive?`, which ignores a workout that has only its timer started.
   - The footer always held a full-width blue Add selected.
   - The tag pills and the equipment pills render only when their catalogue rows exist. The Procfile release step ran only `db:migrate`, so staging very likely had none.
   - Unilateral is stored only on `exercises`. Its edit page was linked from planned rows and the Exercises page only, so exercises added while training could not be changed.
2. **Owner's answer:** the missing tags were confirmed as the cause (the owner had added them by hand). They asked for standard tags (Warm Up, Superset, 1 Partial, 2 Partials) and standard equipment (Dumbbell, Kettlebell, Barbell, Straight Bar, W Bar; Plate loaded and Pin loaded), available when deployed. For 6, they wanted to edit an exercise to make it unilateral after forgetting the box, plus a pill saying it is unilateral, "basically like 7".
3. **Plan mode.** Per CLAUDE.md, I planned first. Three questions to the owner:
   - fix 1–3 in this branch too? **Yes.**
   - the old starters (Assisted, Drop set, EZ bar, Weight plate, Cable, 11 machines)? **Keep both** them and the new list.
   - also create the 18 starter exercises on deploy? **Yes.**
   The plan was approved.
4. **Implementation.** The session's branch `claude/opusplan-3531bb` was renamed to `workout-page-fixes`. Then came the catalogue file and task, the Procfile, the picker footer, Home's button, the unilateral links and pill, the new texts in both languages, and new tests.
5. **One old test contradicted the request.** `equipment_flow_test.rb` expected the text "Bodyweight · Unilateral", which the pill replaces. Following CLAUDE.md, I asked before changing it. The owner said **"Yes, update it"**. It now checks for the pill.
6. **"Finalize it"**: this document, `Issues.md` moves, commit and push.

## 3. Starting point

- **Picker** (`shared/_exercise_picker.html.erb`): the "Create your own" form ended with `f.submit t(".create"), class: "btn btn-light"`. `.btn-light` is `$surface` (white) with a faint `$line` border, the same white as the modal. The footer had one `btn btn-primary w-100` "Add selected", shown whenever the catalogue had exercises.
- **Home** (`pages/_today_box.html.erb:81`): `dashboard.today_summary.exercises.positive? ? t(".continue") : t(".start_workout")`. A workout whose timer was started (or auto-started) has a `WorkoutLog` with `started_at` but no exercises, so it still read "Start workout", although `WorkoutLog#logged?` counts it as logged.
- **Catalogue**: `db/seeds.rb` created the admin, then the 18 starter exercises, the equipment and the set tags, then loaded `db/seeds/data.yml`. On Heroku (branch `heroku-deploy-setup`) the release phase ran only `bin/rails db:migrate`. `db:seed` was deliberately not run there, because it needs `ADMIN_PASSWORD` and would load the owner's real users from `data.yml`. So the staging database had no tags, no equipment and no shared exercises. `workout_sets/_form.html.erb` shows the tag pills only `if set_tags.any?`, and `shared/_equipment_fields.html.erb` shows each pill list only `if names.any?`.
- The seeds' exercise loop used `Exercise.find_or_create_by!(name:)`, which also matched a **user's own** exercise of that name. If a user had a private "Squat", the shared one was never created.
- **Unilateral**: `exercises.unilateral` is the only place it is stored. It was shown as plain text (" · Unilateral") on the planned row, the exercise page and the logged workout card. It could only be changed on `exercises#edit`. That page was reached from the pencil on a **planned** row of a workout day, or from Account → Exercises. A row added while training had only ×, and the logged exercise's Edit page has equipment and a note but no unilateral.

## 4. Changes

### 4.1 Picker footer: Create, then Add selected (issues 1 and 3)

Before:
```erb
<div class="col-12 d-grid">
  <%= f.submit t(".create"), class: "btn btn-light" %>
</div>
...
<% if exercises.any? %>
  <div class="modal-footer">
    <button type="submit" form="<%= id %>-form" class="btn btn-primary w-100"><%= t(".add_selected") %></button>
  </div>
<% end %>
```
After:
```erb
<%= form_with url: url, scope: :exercise, id: "#{id}-create", ... %>   <%# no button inside any more %>
...
<div class="modal-footer">
  <button type="submit" form="<%= id %>-create" class="btn btn-primary w-100" data-picker-filter-target="create"><%= t(".create") %></button>
  <% if exercises.any? %>
    <button type="submit" form="<%= id %>-form" class="btn btn-primary w-100" data-picker-filter-target="add" hidden><%= t(".add_selected") %></button>
  <% end %>
</div>
```
- `data-controller="picker-filter"` moved from `.modal-body` up to `.modal-content`, so the controller reaches the footer.
- The "Add selected" form got `data-action="change->picker-filter#pick"`.
- `picker_filter_controller.js` got targets `create` and `add`, and a `pick()` action: if any `exercise_ids[]` box is checked it shows Add selected and hides Create, otherwise the reverse.
- The buttons stay `<button form=…>` submits, so either one works with the keyboard and without the JS swap (Create is then always shown).
- Create's own form keeps `required` on the name, so pressing Create with an empty name is stopped by the browser as before.

**Why:** the owner asked for Create in Add selected's place until something is ticked. Moving Create to the footer as a primary button also makes it read as a button (issue 1), with no new style.

### 4.2 Home says Continue once the workout is logged (issue 2)

```erb
<%= link_to (dashboard.today_log&.logged? ? t(".continue") : t(".start_workout")), workout_day_path(today_workout, date: today), class: "btn btn-primary w-100" %>
```
**Why:** `WorkoutLog#logged?` (`started_at.present? || workout_log_exercises.any?`) is the app's one definition of a logged workout. It covers both the timer and an added exercise, which the old test (exercises only) missed. The existing "Continue" text is used rather than a new label.

### 4.3 Standard catalogue, created on every deploy (issues 4 and 5)

- **New `db/seeds/standard.rb`.** The starter exercises, equipment and set tags moved here from `db/seeds.rb`, with the owner's new names added:
  - set tags: Warm-up, **Superset** (pt "Bi-set"), **1 Partial** ("1 parcial"), **2 Partials** ("2 parciais"), Assisted, Drop set
  - free weights: Dumbbell, Kettlebell, Barbell, **Straight Bar** ("Barra reta"), **W Bar** ("Barra W"), EZ bar (pt now "Barra EZ"), Weight plate
  - machine types: Plate loaded, Pin loaded, Cable; machines: the same 11 as before
  - shared exercises: the same 18 as before

  One lambda does the work: find by `LOWER(name)` in the given scope, or create; then add `name_pt` only when the record has none.
  ```ruby
  standard = lambda do |scope, name, name_pt, **attributes|
    record = scope.where("LOWER(name) = ?", name.downcase).order(:id).first || scope.create!(name:, **attributes)
    record.update!(name_pt:) if record.name_pt.blank?
  end
  ```
  Exercises are looked up in `Exercise.where(user_id: nil)` only, so a user's own exercise of the same name no longer stands in for the shared one. That fixes the old seed's `find_or_create_by!(name:)`.
- **`db/seeds.rb`** now creates the admin, then `load Rails.root.join("db/seeds/standard.rb")`, then loads `data.yml` as before.
- **`lib/tasks/seed.rake`** has a new `seed:standard` task that loads only `db/seeds/standard.rb`. It needs no `ADMIN_PASSWORD`, and creates no user and nothing from `data.yml`.
- **`Procfile`**: `release: bin/rails db:migrate && bin/rails seed:standard`.

### 4.4 Unilateral changed from the workout, shown as a pill (issues 6 and 7)

- **`ExercisesController#set_return_day`** also sets `@return_to = url_from(params[:return_to])`. `update` redirects to `@return_to || @return_day || exercises_path`.
- **`exercises/_form.html.erb`** keeps `return_to` in a hidden field, and its Cancel goes there. **`exercises/edit.html.erb`**'s back arrow falls back to it too.
- **New links** to `edit_exercise_path`:
  - `workout_days/show.html.erb`: rows added while training get the same muted pencil as planned rows (`workout_day_id`), when they have an exercise.
  - `workout_exercises/show.html.erb` (the exercise page, where sets are added): a muted pencil beside the title, with `return_to: request.fullpath`.
  - `workout_logs/show.html.erb`: each card's ⋯ menu gets "Edit exercise" (`menu_link`, pen icon), with `return_to: request.fullpath`.
- **Pill**: `<span class="chip">Unilateral</span>` replaces the " · Unilateral" text in `_planned_exercise`, the exercise page and the logged workout card, and is added to the rows added while training.
- **New texts**, in both languages:
  - `workout_exercises.show.edit_exercise` ("Edit %{name}" / "Editar %{name}")
  - `workout_logs.show.edit_exercise` ("Edit exercise" / "Editar exercício")
  - `workout_days.show.unilateral` and `workout_days.show.edit_exercise`

## 5. Decisions

- **A rake task in the release phase, not a data migration.** A migration runs once. A list that changes later would need another migration each time. `seed:standard` is idempotent and runs on every deploy, so a name added to `standard.rb` reaches staging on the next deploy. *Rejected:* running `db:seed` on Heroku. It needs `ADMIN_PASSWORD` and loads the owner's real users from `data.yml`, which `heroku-deploy-setup` deliberately avoided.
- **Keep both lists** (owner's choice). Old starters stay alongside the new names, so "EZ bar" and "W Bar" both exist. EZ bar's Portuguese name became "Barra EZ" so the two do not read the same in Portuguese. An existing `name_pt` is never overwritten, so a database that already has "Barra W" on EZ bar keeps it.
- **"Warm-up" keeps its spelling** although the owner wrote "Warm Up". `SetTag#warm_up?` reads the name (auto warm-up), and it accepts either spelling anyway. Changing it would add a second tag next to the existing one.
- **The 18 starter exercises are created on deploy too** (owner's choice), because staging's shared catalogue was empty for the same reason.
- **`return_to` with Rails' `url_from`**, rather than adding a new id parameter for each page. `url_from` returns nil for another host, so the edit page cannot redirect off the app. `workout_day_id` is kept for the workout day's rows, because it already worked and was tested.
- **Issue 6 read as "edit the exercise", not "a per-set unilateral flag"** (owner: "basically like 7"). Unilateral stays a property of the exercise. No new column.
- **The Create button moved to the footer** rather than being restyled in place, so the footer is always one primary action.
- **The branch was renamed** from `claude/opusplan-3531bb` to `workout-page-fixes` (CLAUDE.md: no `claude/` prefix, no digits). The worktree folder keeps its old name.

## 6. How it works now

- **Add exercises**: the foot shows a blue Create. Tick any exercise and it becomes Add selected; untick them all and Create returns. Create submits the "Create your own" form; Add selected submits the ticked ones.
- **Home**: "Start workout" until today's workout has a log with its timer started or an exercise in it, then "Continue".
- **Catalogue**: `bin/rails seed:standard` (or `bin/rails db:seed` locally) creates any missing shared exercise, equipment item or set tag, and adds missing Portuguese names. Nothing existing changes. Heroku runs it on every deploy, after the migrations.
- **Unilateral**: tap the pencil on any exercise row of a workout, on the exercise page, or "Edit exercise" in a logged workout card's ⋯ menu. Tick or untick Unilateral and save; you are brought back to the page you came from. Unilateral exercises show a grey "Unilateral" pill.

To try it: `bin/rails seed:standard`, `bin/rails server`, open today's workout at phone width.

## 7. Tests and verification

New tests:
- `test/integration/workout_page_flow_test.rb`:
  - the footer has a primary Create bound to the create form, a hidden Add selected, and no white Create
  - Home says Continue once the timer is started with nothing in the workout
  - the pencils on planned and added rows; editing from the exercise page and from a logged workout's ⋯ menu returns there; the pill shows on the workout day, the exercise page and the logged workout card
  - an outside `return_to` falls back to Exercises
- `test/tasks/standard_task_test.rb`:
  - `seed:standard` creates the tags, free weights, machine types, 11 machines and 18 shared exercises
  - an existing `name_pt` is kept
  - a user's own "Squat" does not block the shared one
  - no user is created
  - a second run adds nothing

Changed test (with the owner's approval): `test/integration/equipment_flow_test.rb` now expects the Unilateral pill instead of the text "Bodyweight · Unilateral".

Results:
- `bin/rails test`: **209 runs, 2663 assertions, 0 failures, 0 errors, 0 skips.**
- `bundle exec rubocop`: 58 files, no offenses.
- `bundle exec brakeman`: no warnings.
- `bin/rails seed:standard` on a fresh database after `db:prepare`: a second run added nothing (21 equipment, 6 tags).
- Headless Chrome at 390 × 844, server from the worktree on port 3011 against a throwaway database `fitness_app_verify` (dropped afterwards; the development database was not touched):
  - the footer swaps Create ↔ Add selected on tick and untick, both blue
  - Home went from "Start workout" to "Continue" after starting the timer
  - both workout rows have the pencil
  - the exercise page's pencil opened the edit page with `return_to`, and saving Unilateral came back with the pill
  - the pill shows on the workout day
  - no horizontal overflow

Not verified:
- the release step on Heroku itself
- a real phone
- the Portuguese pages (only covered by the locale-keys test)
- the logged workout's ⋯ menu was checked by tests only, not looked at closely in the browser

## 8. Every file changed (23)

App:
- `app/controllers/exercises_controller.rb`: reads `return_to` (through `url_from`) and redirects there after saving.
- `app/javascript/controllers/picker_filter_controller.js`: `create`/`add` targets and `pick()`, which swaps the footer button.
- `app/views/exercises/_form.html.erb`: hidden `return_to`; Cancel goes there.
- `app/views/exercises/edit.html.erb`: back arrow falls back to `return_to`.
- `app/views/pages/_today_box.html.erb`: Continue when `today_log&.logged?`.
- `app/views/shared/_exercise_picker.html.erb`: the create form has an id; Create and Add selected in the footer; the controller is on `.modal-content`.
- `app/views/workout_days/_planned_exercise.html.erb`: Unilateral pill instead of text.
- `app/views/workout_days/show.html.erb`: pencil and pill on rows added while training.
- `app/views/workout_exercises/show.html.erb`: pill and pencil (with `return_to`) in the header.
- `app/views/workout_logs/show.html.erb`: pill on the card; "Edit exercise" in its ⋯ menu.

Texts:
- `config/locales/plan.en.yml`, `config/locales/plan.pt-BR.yml`: `workout_days.show.unilateral`, `edit_exercise`.
- `config/locales/workout.en.yml`, `config/locales/workout.pt-BR.yml`: `edit_exercise` for the exercise page and the logged workout.

Data and deploy:
- `db/seeds/standard.rb` (new): the standard catalogue, idempotent.
- `db/seeds.rb`: loads `standard.rb` instead of its own lists.
- `lib/tasks/seed.rake`: `seed:standard`.
- `Procfile`: release runs `seed:standard` after `db:migrate`.

Tests:
- `test/integration/workout_page_flow_test.rb` (new).
- `test/tasks/standard_task_test.rb` (new).
- `test/integration/equipment_flow_test.rb`: expects the pill (owner approved).

Docs:
- `doc/workout-page-fixes.md` (new): this document.
- `doc/Issues/Issues.md`: the seven Workout page issues moved to "Issues resolved"; two potential issues added.

## 9. Known gaps

- **The release step has not run on Heroku yet.** If `seed:standard` failed there, the release would fail and the deploy would not go live. It ran cleanly on a fresh local database.
- **"EZ bar" and "W Bar" are both offered**, as the owner chose. They are the same bar under two names.
- **CLAUDE.md's code map is not updated** (finalize edits only the change doc and the lists). It does not yet mention `db/seeds/standard.rb`, `seed:standard`, the picker footer swap or `return_to` on the exercise edit page.
- **The Portuguese "Superset" is "Bi-set"**, the usual gym word in Brazil. The owner may prefer another.
- Not seen on a real phone.

Issues.md: moved the seven "Workout page" items to "Issues resolved". Added two potential issues under "## General": the deploy-time seed not yet seen on Heroku, and EZ bar / W Bar shown as two names for one bar.
