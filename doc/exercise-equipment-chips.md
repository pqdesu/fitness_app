# exercise-equipment-chips

## Summary

Two changes to how an exercise's equipment is edited and shown:

1. **Edit exercise (the pencil) has the equipment fields.** Before, they showed only when an exercise was created. Saving a new equipment there also copies it onto the user's own plans with that exercise. Logged workouts and other users' plans keep what they had.
2. **A lift's equipment is a rounded chip** ("Plate loaded Hack squat · Bull") on its rows: the split page (new there), a workout day, a logged workout and the exercise page. Each row reads as the name on line one, then one tidy line of chip and muscle group.

State: all 213 tests pass, rubocop reports no offenses, brakeman no warnings. The layout was seen at 390 px and 1280 px on a mock-up of the rows using the app's compiled stylesheet, not on the signed-in pages (see Tests and verification). The owner looked at the first version of the chip on the split page and the workout day page, which led to the layout fix.

The branch was created as `claude/issues-md-line-7-exercise-2f6392`, renamed `exercise-edit-equipment`, then `exercise-equipment-chips` once it also covered the chips.

## Timeline

1. **"Investigate the issue on Issues.md on line 7, exercise page"** (`investigate-issues`). The issue: Edit exercise has no machine or equipment. Traced to `exercises/_form.html.erb:14`, `if exercise.new_record?` around the equipment fields; the controller already permitted `Equipped::ATTRIBUTES` on update, so only the view hid them. An exercise's equipment is only what new lifts copy once (`Lift#start_with_exercise_equipment`, `on: :create`). The issue left a question open: should saving change only new lifts, or the plans too?
2. **Owner: "Also my plans".** Planned (plan mode, approved), then built: the form shows equipment on edit, and `ExercisesController#update` copies a changed equipment onto the user's own planned rows. An older test ("the muscle group is chosen from the list, not typed") read every `.choices label` on the edit page and so broke when the equipment pills appeared there; asked the owner, who said "Yes, narrow it", and its selector became `#exercise_muscle_group_list label`.
3. **Owner: "display the name of the machine and type of machine on the exercise pill of all the workout pages, history even on splits".** Asked three questions. Answers: add it to the split page's plan rows (not Home's Today box, not History's list, which shows no exercises); a rounded chip, not grey text; the full label (type, machine, brand). Planned and built `equipment_chip`. Two older tests expected the grey text; the owner said "Yes, update them".
4. **Owner (screenshots of the split page, wide and at phone width): "the pill is a bit off and on mobile it looks too messy, use impeccable and other UI skills to check and fix".** Ran the `impeccable` skill (polish). Cause: on the split page the name, chip and muscle group were inline in one plain `<div>`, so they wrapped wherever the width ran out; and a padded chip with a smaller font sits above the text's baseline when inline. Fixed with a `.row-meta` line (flex, centred) under the name, on every row that shows the chip.
5. **Owner: "Finalize the branch".** This doc, Issues.md, commit, push, pull request.

## Starting point

- Edit exercise: name, Portuguese name, muscle group, Unilateral. No equipment. A lift's machine was changed only per lift: its exercise page's Equipment row, or a logged card's ⋯ → Edit.
- Equipment was grey text (`equipment_text(lift)`) under the name on a workout day, a logged workout's cards and the exercise page. The split page's plan rows showed the muscle group only.

## Changes

### 1. Equipment on Edit exercise

`app/views/exercises/_form.html.erb`, before:

```erb
<% if exercise.new_record? %>
  <div class="mb-3">
    <%= render "shared/equipment_fields", f:, id: "exercise" %>
    <div class="form-text"><%= t(".equipment_hint") %></div>
  </div>
<% end %>
```

After: the block is always there, and its hint depends on the page:

```erb
<div class="form-text"><%= t(exercise.new_record? ? ".equipment_hint" : ".edit_equipment_hint") %></div>
```

`config/locales/plan.en.yml` and `plan.pt-BR.yml`, new key `exercises.form.edit_equipment_hint`:
- en: "Saving changes your plans with this exercise. Logged workouts keep theirs."
- pt-BR: "Salvar muda seus planos com este exercício. Treinos registrados mantêm o deles."

### 2. The user's plans follow

`app/controllers/exercises_controller.rb`:

```ruby
def update
  if @exercise.update(exercise_params)
    follow_equipment_on_own_plans
    ...

def follow_equipment_on_own_plans
  return unless @exercise.saved_changes.keys.intersect?(Equipped::ATTRIBUTES.map(&:to_s))

  current_user.workout_exercises.where(exercise: @exercise).update_all(@exercise.slice(*Equipped::ATTRIBUTES))
end
```

- Runs only when one of the equipment columns changed, so a rename or a muscle group change leaves the plans alone.
- `current_user.workout_exercises` (the existing `has_many through` on `User`) limits it to the user's own plans.
- `update_all` skips validations and callbacks: the values come from the exercise, which already went through `Equipped`'s own tidying and validation, so they are valid for a lift too. It does not touch `updated_at` on the plan rows.

### 3. `equipment_chip`

`app/helpers/lifts_helper.rb`:

```ruby
def equipment_chip(lift)
  tag.span(equipment_text(lift), class: lift.cardio? ? "text-muted small" : "chip")
end
```

Cardio has no equipment (its label is "Cardio"), so it keeps plain grey text. It is used in:

- `splits/show.html.erb`: new. The plan row's `<div>` became `<div class="row-text">` with a `.row-meta` line: chip (left out for cardio, whose muscle group already says Cardio), then the muscle group.
- `workout_days/_planned_exercise.html.erb`: `.row-meta` with the chip, the Unilateral chip, then the muscle group. Before: one grey line "equipment · muscle group" with Unilateral as a chip on its own line.
- `workout_days/show.html.erb` (an exercise added while training): `.row-meta` with the chip, Unilateral, then "Added to this workout". A cardio row keeps "Cardio · Added to this workout" as one grey line, as before.
- `workout_logs/show.html.erb` (a logged exercise's card header): `.row-meta` with the chip, Unilateral, the sets chip, then "Top 100×8". Before: "Free weights · Top 100×8" through `time_parts`, then the chips.
- `workout_exercises/show.html.erb` (the exercise page heading): the line under the name is a `.row-meta` with the chip and Unilateral.
- Not changed: the exercise page's folded Equipment row (`workout_exercises/show.html.erb`, "Equipment · Machine · Bull"), which summarises a form.

### 4. The row layout

`app/assets/stylesheets/components/_lists.scss`:

```scss
.row-text { display: flex; flex: 1; flex-direction: column; align-items: flex-start; gap: .25rem; min-width: 0; overflow-wrap: break-word; }
.row-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: .25rem .5rem;
  max-width: 100%;
  .chip { min-width: 0; }
}
```

- `.row-text` moved out of `.row-link` in `components/_row_link.scss` so the split page's rows, which are not links, use it too. It gained `gap: .25rem`, so the name, the meta line and the sets chip are evenly spaced (before, the sets chip sat tight under the line above it).
- `.row-meta` centres the chip and the words on each other, which fixes the chip sitting high. A chip too long for the line takes the whole line and ends in "…" (the chip's own `text-overflow: ellipsis`, made able to shrink by `min-width: 0`); the muscle group then drops to the next line.

### 5. Tests

- `test/integration/exercises_flow_test.rb`, new:
  - "editing an exercise's equipment changes the user's plans, not logs or other users' plans": the edit page has the equipment and brand fields; saving a machine with a brand changes the exercise and the user's planned row, not a logged entry or the admin's planned row; a save of the muscle group alone leaves a planned row's own equipment alone.
  - "a lift's equipment is a chip on the split page and the workout pages, cardio has none": "Plate loaded Chest press · Hammer" is one `.chip` on the split page, the workout day, the logged workout and the exercise page; no "Cardio" chip on the split page or the workout day.
  - "the muscle group is chosen from the list, not typed": its selector narrowed from `.choices label` to `#exercise_muscle_group_list label` (owner's OK), since the edit page now has equipment pills too.
- `test/integration/equipment_flow_test.rb`: "Bodyweight · Chest" as one grey line became a "Bodyweight" chip and "Chest" in grey (owner's OK).
- `test/integration/design_polish_flow_test.rb`, "a logged workout's meta line keeps each part whole with its separator": the equipment is no longer a `time-part`, so the line has one part (the top set, with no trailing "·"), and the test also checks the "Free weights" chip (owner's OK).

### 6. CLAUDE.md

The Equipment bullet now says a lift's equipment is a chip (`equipment_chip`) on its rows, and that Edit exercise copies a changed equipment onto the user's own plans (`ExercisesController#follow_equipment_on_own_plans`).

## Decisions

- **Plans follow, logs do not** (owner chose "Also my plans"). Logged workouts record what was used that day, so they keep it.
- **Only the user's own plans**, not other users' plans of a shared exercise: another user may use a different machine. Rejected: following a rename's lead (`Exercise#rename_linked_lifts` renames everyone's lifts).
- **Only when the equipment changed** (`saved_changes`), so editing a name does not reset a plan row whose machine was set on its own exercise page.
- **`update_all` in the controller**, not a model callback: the model does not know the current user. Rejected: a per-row `update!` loop (more queries for the same result).
- **Chip for every equipment**, free weights and bodyweight too, not only machines, so every row reads the same. Assumption: the owner asked about machines; this was in the approved plan.
- **Cardio keeps plain text**: "Cardio" is not equipment.
- **Not on Home's Today box or History's list** (owner's answer).
- **The second line holds chip, Unilateral, then the muscle group or "Added"**: what the exercise is first, then where it belongs. On the logged card, the result (sets chip, top set) comes after.
- **Verification on a mock-up**: the development admin login was refused with the seed default, and other passwords were not tried. The rows were rebuilt in a scratch page with the same classes against the running app's compiled CSS.

## How it works now

- Edit exercise (any pencil, or the catalogue's ⋯ → Edit) shows the equipment pills: free weights (with the machine they are used on), a machine (type, which machine, brand) or bodyweight. Saving a change updates the exercise and every planned row of it on the user's splits; logged workouts and other users' plans stay as they were. A new lift still starts with the exercise's equipment.
- Every exercise row on the split page, a workout day and a logged workout, and the exercise page's heading: the name, then a line with the equipment chip, Unilateral, then the muscle group (or "Added to this workout", or the sets and top set).

To try it: `bin/rails server -p 3001` from the branch, open a split, then a workout day, then an exercise's pencil.

## Tests and verification

- `bin/rails test`: 213 runs, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Mock-up of split and workout day rows at 390 px and 1280 px (impeccable `shot`), real classes and the app's compiled CSS: the chip centred on the muscle group, a long label cut with "…", no sideways scroll.
- Not verified: the signed-in pages in a browser after the layout fix (the owner saw the first version); the logged workout card and the exercise page heading in a browser; a real phone; Portuguese labels in the chip; the edit page's equipment fields in the browser (only by test).

## Every file changed (17)

Code:
- `app/controllers/exercises_controller.rb`: `follow_equipment_on_own_plans` after a successful update.
- `app/helpers/lifts_helper.rb`: `equipment_chip`.
- `app/views/exercises/_form.html.erb`: equipment fields on edit too, with their own hint.
- `app/views/splits/show.html.erb`: plan rows get `.row-text` and a `.row-meta` line with the chip.
- `app/views/workout_days/_planned_exercise.html.erb`: chip, Unilateral and muscle group on one `.row-meta` line.
- `app/views/workout_days/show.html.erb`: an added exercise's chip, Unilateral and "Added" on one line; cardio as before.
- `app/views/workout_logs/show.html.erb`: a logged card's line is chip, Unilateral, sets chip, top set.
- `app/views/workout_exercises/show.html.erb`: the heading line is a `.row-meta` with the chip.

Styles:
- `app/assets/stylesheets/components/_lists.scss`: `.row-text` (moved here, with a gap) and `.row-meta`.
- `app/assets/stylesheets/components/_row_link.scss`: `.row-text` moved out.

Texts:
- `config/locales/plan.en.yml`, `config/locales/plan.pt-BR.yml`: `edit_equipment_hint`.

Tests:
- `test/integration/exercises_flow_test.rb`: two new tests; one selector narrowed.
- `test/integration/equipment_flow_test.rb`: expects the chip.
- `test/integration/design_polish_flow_test.rb`: expects one time-part and the chip.

Docs:
- `CLAUDE.md`: the chip and the Edit exercise equipment.
- `doc/Issues/Issues.md`: the Exercise page issue moved to resolved; potential issues added.
- `doc/exercise-equipment-chips.md`: this file.

## Issues.md

- Moved to "Issues resolved": Exercise page, "Edit exercise (the pencil) has no machine or equipment…".
- Potential issues added under "Exercise page": a machine set on one lift is replaced when the exercise's equipment is edited; the chips not seen signed in or on a phone after the layout fix.

## Known gaps

- Editing an exercise's equipment overwrites every one of the user's planned rows of it, including a row whose machine was set on purpose on its exercise page (e.g. the same exercise on two days with two machines). Not asked about.
- Today's logged entry does not follow an Edit exercise change (the exercise page's own Equipment row does update it).
- The layout fix was seen on a mock-up only, not on the signed-in pages or a phone.
