# everyone-manages-lists

## Summary

Every user now manages the shared lists:
- they add, rename and delete the equipment and the set tags
- they add exercises to the shared catalogue and edit the catalogue's exercises

The admin keeps two extras: deleting a catalogue exercise, and the Users page (make or unmake an admin, delete a user).

The change is code only: no user, admin flag or other record was changed in the database.

State: `bin/rails test` passes (194 runs, 2458 assertions, 0 failures), `rubocop` and `brakeman` report nothing, and the pages were checked as a regular user in Chrome at 390 px.

The branch `portuguese-translation` is built on this one, so this pull request goes in first.

## Timeline

1. **The owner asked to check the new issues** about the workout day, workout and Month pages (`doc/Issues/Issues.md`). They were investigated with the `investigate-issues` skill, and nothing was changed.
2. **The owner asked whether two of them come from an admin-only rule**: "Tags don't show on mobile" and "Where are Plate loaded, Pin loaded, Dumbbell and Kettlebell?". The owner wrote:

   > isnt it because it is for ADMIN only? I want for regular users to also add tags and change the plate loaded stuff. Basically i want admin to be able to delete catalogue workouts and thats it nothing else the rest all the users should be able to do it

   Two answers were collected from the owner:
   - **Users page:** stays admin-only (owner's answer: "Keep admin-only").
   - **The owner's note "Add that to the rails:dbmigrate but no data only the migrate"** means "Permissions untouched in data" (owner's answer): no user is made admin and nothing changes in the database.
3. **The plan was approved and built in this worktree.** The tests that pinned the old admin-only rule were rewritten to the new rule.
4. **Committed on the owner's "Commit, start Part B"**, after the seed-data update. The seed file did not change.
5. **Finalized on the owner's "finalize both branches".**

## Starting point

- **Equipment** (`Admin::EquipmentItemsController`) and **set tags** (`Admin::SetTagsController`) each had `before_action :require_admin!`. A regular user was sent back to Home with "Only an admin can do that." The links to both pages sat inside `current_user.admin?` on the Account page and in the user menu.
- **The catalogue:**
  - `ExercisesController` refused `new`/`create` to anyone but an admin ("Only an admin can manage the exercise catalogue.").
  - `set_exercise` let a regular user edit or delete only their own exercises.
  - `ExercisePicker#shared_exercise_requested?` ignored "Add to the shared catalogue" unless the user was an admin, and the tick box was drawn only for an admin.
  - The pencil on a planned row of a workout day (`workout_days/_planned_exercise`) was admin-only.
- **Picking was already open to everyone.** A regular user could already pick tags and equipment: the add-set tag pills (`LiftsHelper#set_tags`) and the equipment pills (`LiftsHelper#equipment_names`) have no admin check. The issues about tags not showing on a phone and about the missing Plate loaded, Pin loaded, Dumbbell and Kettlebell options therefore have another cause. They stay open until the owner says how the phone reaches the app.

## Changes

### Equipment and set tags: every user

- **`app/controllers/admin/equipment_items_controller.rb`, `app/controllers/admin/set_tags_controller.rb`:** `before_action :require_admin!` removed, and the class comments updated.
  ```ruby
  # before
  class SetTagsController < ApplicationController
    before_action :require_admin!
    before_action :set_tag, only: [:edit, :update, :destroy]
  # after
  class SetTagsController < ApplicationController
    before_action :set_tag, only: [:edit, :update, :destroy]
  ```
- **Links:** `app/views/devise/registrations/edit.html.erb` (Account) and `app/views/shared/_navbar.html.erb` (user menu) now show Equipment and Set tags to everyone. Users stays inside `if current_user.admin?`.

### The catalogue: everyone adds and edits, only an admin deletes

- **`app/controllers/exercises_controller.rb`:** the `require_admin!` filter on `new`/`create` is gone. `set_exercise` now finds every exercise the user can see for edit and update, and for destroy only a regular user's own:
  ```ruby
  def set_exercise
    scope = action_name == "destroy" && !current_user.admin? ? current_user.exercises : Exercise.visible_to(current_user)
    @exercise = scope.find(params[:id])
  end
  ```
  A regular user deleting a shared exercise gets a 404, as before.
- **`app/controllers/concerns/exercise_picker.rb`:** `shared_exercise_requested?` no longer checks `admin?`, so ticking "Add to the shared catalogue" puts the new exercise there for anyone.
- **`app/views/shared/_exercise_picker.html.erb`:** "Add to the shared catalogue" is drawn for everyone. The × that deletes an exercise from the pop-up stays admin-only, unchanged.
- **`app/views/exercises/index.html.erb`:**
  - the New exercise button and the intro text are for everyone
  - every row has a ⋯ menu with Edit
  - Delete is shown when the user is an admin or the exercise is their own
- **`app/views/exercises/_form.html.erb`:** the comment no longer says only an admin reaches the form.
- **`app/views/workout_days/_planned_exercise.html.erb`:** the rename pencil shows for every planned row that has an exercise.
- **`app/helpers/lifts_helper.rb`:** three comments say "shared" instead of "the admin's".

### Tests rewritten to the new rule

The owner asked for the change, so these tests now check the new rule. Each keeps every check that still holds. The checks that a regular user cannot delete a catalogue exercise, and cannot reach another user's own exercise, are kept or added.

- `test/integration/exercises_flow_test.rb`:
  - "only admins manage the exercise catalogue" → "every user adds to the catalogue and edits it, and only an admin deletes from it"
  - "an admin renames an exercise from the workout day" → "every user renames an exercise from the workout day"
  - "an admin renames from a pencil on a planned row and a normal user has none" → "every user renames from a pencil on a planned row"
- `test/integration/equipment_flow_test.rb`: "only an admin manages the equipment catalogue" → "every user manages the equipment catalogue", run as a regular user.
- `test/integration/set_tags_flow_test.rb`: "only an admin manages the set tags" → "every user manages the set tags", run as a regular user.
- `test/integration/logging_flow_test.rb`: a regular user ticking "shared" now puts the exercise in the catalogue, and the picker shows the tick box.
- `test/integration/accounts_flow_test.rb`: a catalogue exercise's Edit is no longer in the "not reachable" list. Deleting it is added to the refused requests, and the test checks it still exists.

The picker's "a normal user has no × … not even for their own exercise" test was not changed. The owner did not ask for that, so the × stays admin-only.

### Docs

- `CLAUDE.md`:
  - the product rules on the catalogue and the admin role now carry the owner's words of 2026-12-01
  - the code map's lines on the pencil, Equipment and Set tags are updated
- `doc/Prompt/project-context.md`: the catalogue rule, decision 14 (the admin's extras) and the Exercises page line follow the new rule.
- `doc/Issues/Issues.md`: see below.

## Decisions

- **Routes and class names stay `Admin::…`, `/admin/equipment`, `/admin/tags`.** Renaming them would touch the routes, the views, the tests and the page-title map for no change users see. The CLAUDE.md code map says the name stayed when the pages were opened to everyone.
- **The × in "Add exercises" stays admin-only.** An existing test pins that a regular user has none, not even for their own exercises, and the owner did not ask to change it. Users still delete their own exercises from the Exercises page.
- **A shared exercise's Delete is hidden for regular users, and refused with a 404 if called anyway.** This follows the owner's "admin to be able to delete catalogue workouts and that's it".
- **The New exercise page keeps "Add to the shared catalogue" ticked by default**, as it was for the admin. In "Add exercises" it stays unticked, so a quick exercise is still private unless asked for.
- **The Users page stays admin-only** (owner's answer).
- **No data change** (owner's answer): admin flags and records are as they were.

## How it works now

Sign in as a regular user (in development, `notadmin@example.com`, if it was created by the seed data with the default password):
- Account and the user menu show Equipment and Set tags. Both pages add, rename and delete.
- Exercises has New exercise, and every exercise has Edit; Delete only on your own.
- "Add exercises" has "Add to the shared catalogue" under Create.
- A workout day's planned rows have the rename pencil.

As an admin, everything above, plus Delete on catalogue exercises (the Exercises page and the × in "Add exercises") and the Users page.

## Tests and verification

- `bin/rails test`: 194 runs, 2458 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- **Seed data:** `bin/rails seed:dump` left `db/seeds/data.yml` unchanged. `test/lib/seed_data_test.rb` passes.
- **Browser:** checked as `notadmin@example.com` in Chrome, in a 390 px frame, without changing any data:
  - Account shows Equipment, Set tags and Log out
  - `/admin/tags` and `/admin/equipment` open with their add forms
  - Exercises has New exercise, 19 Edit links and no Delete on catalogue exercises
  - "Add exercises" on a new workout shows "Add to the shared catalogue" and no ×
- **Not verified:**
  - a real phone
  - the workout day pencil in the browser (that user has no split; the tests cover it)
  - adding or renaming in the browser (left to the tests, so the shared development data stayed as it was)

## Every file changed (19)

**Controllers**
- `app/controllers/admin/equipment_items_controller.rb`: no admin check; comment.
- `app/controllers/admin/set_tags_controller.rb`: no admin check; comment.
- `app/controllers/concerns/exercise_picker.rb`: anyone can ask for the shared catalogue.
- `app/controllers/exercises_controller.rb`: everyone adds and edits; only an admin deletes a shared exercise.

**Helpers**
- `app/helpers/lifts_helper.rb`: comments only.

**Views**
- `app/views/devise/registrations/edit.html.erb`: Equipment and Set tags buttons for everyone.
- `app/views/exercises/_form.html.erb`: comment.
- `app/views/exercises/index.html.erb`: New exercise and Edit for everyone; Delete for an admin or the owner.
- `app/views/shared/_exercise_picker.html.erb`: "Add to the shared catalogue" for everyone.
- `app/views/shared/_navbar.html.erb`: Equipment and Set tags in the user menu for everyone.
- `app/views/workout_days/_planned_exercise.html.erb`: rename pencil for everyone.

**Tests**
- `test/integration/accounts_flow_test.rb`: a catalogue exercise's Edit is reachable; its delete is refused.
- `test/integration/equipment_flow_test.rb`: a regular user manages the equipment.
- `test/integration/exercises_flow_test.rb`: the catalogue, the day's rename and the pencil for everyone.
- `test/integration/logging_flow_test.rb`: "shared" ticked by a regular user.
- `test/integration/set_tags_flow_test.rb`: a regular user manages the tags.

**Docs**
- `CLAUDE.md`: product rules and code map.
- `doc/Issues/Issues.md`: resolved entry and a potential issue.
- `doc/Prompt/project-context.md`: the new rule.

This doc, `doc/everyone-manages-lists.md`, is added by the finalize commit.

## Issues and features moved

- **`doc/Issues/Issues.md`, "Issues resolved" → "Exercises":** added "Only an admin managed the catalogue, the equipment and the set tags", with the owner's words and "Fixed on `everyone-manages-lists`".
- **Not moved:** the open Workout page items "I can not see tags on Mobile" and "where is the plate loaded, pin loaded and dumbbells kettlebell options?" stay open. This branch shows they are not caused by an admin check.
- **Potential issues → "General":** added "Any user changes the shared lists for everyone". Renaming a catalogue exercise, an equipment item or a tag changes it for every user, deleting a tag takes it off every user's sets, and nothing records who did it.
- **`doc/Features/Features.md`:** nothing moved. Its equipment and tag items were already done, by earlier branches.

## Known gaps

- Nothing records who renamed or deleted a shared item (see the potential issue above).
- The `/admin/…` addresses and `Admin::` class names now serve every user.
- The two phone issues (tags, equipment options) are still open and unexplained.
