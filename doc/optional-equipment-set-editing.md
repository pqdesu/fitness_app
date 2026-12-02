# Optional equipment, bodyweight per set, and the set row and its edit

Branch: `optional-equipment-set-editing` (first `claude/issues-md-line-5-0d48bf`, then `optional-equipment-work`; renamed for a clean name).

## 1. Summary

This branch fixes the open issue "The equipment setting for the exercise has to be optional" (`doc/Issues/Issues.md`, Exercises, the first item), then, at the owner's request in the same session, reworks how a set is shown, added and corrected:

- **Equipment is optional.** A lift or an exercise may have none: "Not set" is the first equipment pill and the default (`equipment` is NULL). Bodyweight left the equipment kinds. The sub-lists (which free weight, which machine…) lost their own "Not set" pill. The machine brand is optional. The equipment section is folded and reads "Equipment (optional)" on the exercise forms. Bare "Free weights" lifts (no name, no machine) became Not set.
- **Bodyweight is a mark on each set** (`workout_sets.bodyweight`), chosen with a BW switch beside the weight's title. With BW on, the weight field leads with "BW +" (added to the body) or "BW −" (taken off it), tapping it flips the sign. Saved weights read "10 kg + BW" / "10 kg − BW".
- **One weight field** (`workout_sets/_weight_field`) shared by Add set and a set's Edit: "Weight" with the BW switch, then one box with the number on the right just before "kg".
- **Reps are a 1–99 wheel** (a select, which a phone shows as its native scroll), in Add set and Edit.
- **The set table** is one row per set: Set · Weight × Reps · Rest · ⋯, fixed column widths, the weight hugging the "×" from the left and the reps from the right so "×" stands midway, the rest (moved from a line of its own to its column) centred.
- **A set's Edit** replaces the row with fields under their own columns (with small titles), the rest in one typed "00:00" box, "+ Tags" to open the tag choices (a tick waits for Save), and Cancel / Save, thinner, across the whole row. A set's tag chips sit on the right after "Tags:".

State: `bin/rails test` 216 runs, 2830 assertions, 0 failures; rubocop clean; brakeman 0 warnings; the Impeccable detector reports nothing on the changed files. Pages checked in headless Chrome at 390 and 320 px wide.

## 2. Timeline

1. **Investigate Issues.md line 5** (the `investigate-issues` skill): traced the "mandatory" feel to `equipment` being NOT NULL with default `free_weights`, `Equipped::EQUIPMENT` having no empty choice, the "Free weights" label of a bare lift, and the required machine brand; Bodyweight was an equipment that really changes a set's weight.
2. **Owner's answers**: switching Dumbbell · Bench to Plate loaded · Incline press already works in one save (explained); Bodyweight should be an option when adding the weight; bare Free weights should become Not set.
3. **Plan** (plan mode, approved), with the owner's picks: BW as a button inside the weight field, brand optional, fold the section and say "(optional)".
4. **Built** the migration, optional equipment, the per-set BW mark, seeds, locales, docs, tests; checked at phone width.
5. **"Use Impeccable for UI checks"** (saved to memory): ran an Impeccable critique (two isolated agents: design review and detector/browser evidence), score 25/40; fixed all five priority issues (stale "Not set" fold row, the negative-weight trap when BW is turned off, ⋯ → Edit focusing the BW box, cramped 320 px edit, a dead Cardio equipment row) plus BW styled like the tag pills and a "± kg" hint.
6. **BW as a switch beside "Weight kg"**, the field "BW ± [number] kg"; then **Reps beside the weight** (weight ¾, reps ¼).
7. **"kg" always shown, one border and one focus ring for the whole field**, "±" with its own divider.
8. **"Weight" hint** (the owner's own edit, made to work through I18n; the design-polish test updated with the owner's OK), and **"Bodyweight ±" → "BW + / BW −"** flow.
9. **Alignment** (Impeccable): the weight 2 px above the reps (the "kg" stretched the line), and "+"/"−" sitting low (raised by what each font is off, measured from its glyphs: Inter 0.075em, Plus Jakarta Sans 0.12em).
10. **Set row and edit layout**: rest moved into its own column; edit on one line; weight/reps 3 digits wide; rest "00:00"; Cancel left / Save right.
11. **Tags editable in Edit**, buttons at the bottom and thinner, the Edit laid out like Add set (shared weight partial).
12. **Reps wheel 1–99**, number on the right and a narrower box, Weight – Reps – Rest on one row, tags behind "+ Tags", Cancel/Save across the row; the rest briefly two native wheels (minutes : seconds).
13. **"kg" smaller and apart from the number, rest wheels apart and on the right, columns Set ··· Weight · Reps ·· Rest everywhere.**
14. **"×" between weight and reps everywhere, the rest one typed box again, fields aligned with the columns, BW toggle removed** (the owner chose the unit wheel "kg / kg + BW / kg − BW", reading "10 kg + BW").
15. **"×" level with the figures and everything centred; the BW toggle back** beside "Weight", the field number-left / kg-right with "BW +" / "BW −" when on.
16. **"×" centred between weight and reps** (weight right, reps left in their columns).
17. **Number next to "kg"; a set's tags on the right after "Tags:".**
18. **Finalize.**

## 3. Starting point

- `exercises`, `workout_exercises`, `workout_log_exercises`: `equipment` string NOT NULL default `free_weights`; `Equipped::EQUIPMENT` = free_weights, machine, bodyweight; `machine_brand` required for a machine; every exercise in the dev database was a bare "Free weights" and showed a "Free weights" chip.
- The equipment form: Free weights / Machine / Bodyweight pills, each sub-list with a "Not set" pill.
- Bodyweight was an equipment: on a bodyweight lift the Add set weight field had a ± and could be negative (`WorkoutSet#bodyweight?` read the lift).
- The set table: Set | Weight | Reps, a "Rest ~3 min" line above each set; Edit turned the numbers into fields in place, with a rest picker (minutes, or minutes and seconds) and Save / Cancel.

## 4. Changes

### Database — `db/migrate/20261202100000_make_equipment_optional.rb`
- `workout_sets.bodyweight` boolean, default false, NOT NULL; sets of lifts whose equipment was `bodyweight` get `true`.
- In the three lift tables: `equipment` default NULL and nullable; rows that were `bodyweight`, or `free_weights` with no `equipment_name` and no `free_weight_machine`, become NULL.
- `down`: NULL → `free_weights`, defaults back, lifts with a bodyweight set back to `bodyweight`, column dropped.
- `db/schema.rb` dumped from a copy of the dev database (see 7).

### Optional equipment
- `app/models/concerns/equipped.rb`: `EQUIPMENT` without bodyweight; `inclusion` with `allow_nil`; brand no longer required (60-char limit kept); `normalize_equipment` turns blank into nil and a blank kind clears every detail; `equipment_label` returns nil when not set; `bodyweight?` removed.
- `app/helpers/lifts_helper.rb`: `equipment_chip` shows nothing when the label is blank.
- `app/views/shared/_equipment_fields.html.erb`: "Not set" first pill; sub-lists without "Not set"; label "Equipment (optional)"; `fold:` (one row "Equipment (optional) · Not set ›") used by `exercises/_form` and `shared/_exercise_picker`; `hide_label:` on the exercise page; a section wrapper (`.equipment-section`) so the Cardio pill hides it whole with its hint (`components/_choices.scss`).
- `app/javascript/controllers/reveal_controller.js`: an optional `current` target, the folded row, updates to the picked kind (fixes the stale "Not set").
- `app/views/shared/_choices.html.erb`: `hide_label` (the legend stays for screen readers).
- `app/views/workout_exercises/show.html.erb`: the folded row shows "Not set" (muted) when blank.
- `config/locales/home.*.yml`, `workout.*.yml`: "(optional)" texts.

### Bodyweight per set and the weight field
- `app/models/workout_set.rb`: `bodyweight` column (the old `bodyweight?` delegation removed); `WEIGHT_SIGNS = %w[plus minus]`; `rest_clock` ("03:00").
- `app/controllers/workout_sets_controller.rb`: permits `bodyweight`, `weight_sign`, `rest_clock`; `weight_with_sign` gives the number its sign when BW is on ("BW −" saves a negative weight; without a sign, a signed weight is taken as it comes); `update` passes the set so the rest can compare.
- `app/views/workout_sets/_weight_field.html.erb` (new): "Weight" + BW switch (`role=switch`), one box: a sign choice of two visually hidden radios whose shown label ticks the other one (CSS shows the ticked one's label — the flip needs no script), the number (right-aligned, the box holds it alone) and "kg"; in Edit (fields outside the form) a hidden `bodyweight=0` so a note or a tag saved with the set keeps the mark.
- `app/helpers/lifts_helper.rb#format_weight`: a bodyweight weight reads "10 kg + BW" ("Bodyweight" on a wide screen), the unit quiet (`span.unit`), the sign raised (`span.weight-sign`); `reps_options` (1–99 plus the set's own value).
- `app/models/workout_summary.rb`: the top weight leaves out bodyweight *sets*; `workout_log_exercise.rb` comment.
- `app/javascript/controllers/sign_controller.js`: removed (the radios replace it).

### Add set — `app/views/workout_sets/_form.html.erb`
- One row: the shared weight field, "×", reps as a wheel (blank "reps" before the first set), and on an earlier day the "~min" rest wheel on the right; Add set on its own row below.

### The set row and its Edit — `app/views/workout_sets/_set.html.erb`, `_table.html.erb`
- Header: Set · Weight · (×) · Reps · Rest · ⋯.
- View row (`tr.set-row`, the Edit's view target): badge, weight, "×" column, reps, rest (`rest_text`: "2:15", "~3:00"), ⋯ (its Edit gives the cursor to the weight).
- Edit row (`tr.set-edit-row`): the shared weight field, "×", the reps wheel, the rest in one typed box (`clock_input_controller.js`: digits fill from the right) — each under its column with a small title.
- Tags row: chips on the right after "Tags:"; "+ Tags" (only while editing) opens the tag choices.
- Actions row (`tr.set-edit-actions-row`): Cancel left, Save right, half each, across the whole row.
- `app/javascript/controllers/row_edit_controller.js`: toggles `is-editing`; a tag tick or note change waits for Save while editing; the cursor fallback skips checkboxes and hidden inputs.
- `app/helpers/application_helper.rb#rest_text`: "2:15" / "~3:00".

### Styles — `app/assets/stylesheets/pages/_workout_log.scss`
- Set table: `table-layout: fixed`, fixed widths for Set, ×, Reps, Rest, ⋯ (weight takes the rest), weight right / reps left / rest centred, "×" midway and level with the figures (raised 0.065em, measured), smaller widths under 360 px.
- `.unit` line-height 1 (the weight no longer sits above the reps); `.weight-sign` raised 0.075em (Inter), measured from the glyphs.
- The weight field (`.weight-group`): one border, one focus ring, 44 px on touch, the sign choice shown with BW on, a container query drops the "BW" word when the box is under 7rem.
- Wheels (`.wheel-select`), the edit row, tags row, actions row.

### Seeds
- `lib/seed_data/catalogue.rb`: no `free_weights` default; `dumper.rb`: exercise equipment written as is, a set's `bodyweight: true`; `loader.rb`: reads it; `db/seeds/data.yml`: the 20 bare `equipment: free_weights` lines removed.

### Docs
- `CLAUDE.md` (product rule on equipment and bodyweight; code map entries for the set row, Edit, rest, equipment and bodyweight), `doc/Prompt/project-context.md`.

## 5. Decisions

- **NULL for Not set**, not a `"none"` value: a lift with no equipment simply has none; the label is nil and no chip shows.
- **Data step in the migration**: bare Free weights → Not set (the owner's yes), bodyweight lifts → their sets marked, lift Not set.
- **The dev database was not migrated**: `master` cannot read a NULL equipment, and the worktree shares the dev database with the main folder. The migration and the browser checks ran on a copy (`fitness_app_optional_equipment`); the owner runs `bin/rails db:migrate` after merging.
- **BW per set, not per exercise** (the owner: "an option when adding the weight").
- **The BW sign without JavaScript**: two radios, each shown label ticking the other — works with Turbo morphs and Cancel's form reset, no state to drift. (Earlier rounds used a Stimulus controller with a `formdata` hook, then a unit wheel; both replaced at the owner's request.)
- **Server signs the weight** (`weight_with_sign`): the box holds the number alone (a phone keypad has no minus).
- **Fixed column widths** so the Edit's fields can sit under the titles; "×" in its own column; weight right / reps left so "×" is midway in every row (a centred weight in a wide column could not be).
- **Rest in Edit as one typed box** (the owner's pick over one wheel of times); an "about" rest stays about while its seconds are 00; sent unchanged it leaves the rest alone.
- **Reps wheel starts at 1** (the owner: "1 to 99"); a set already at 0 keeps it as an option.
- **Tests that described the old behaviour were rewritten** only where the owner had asked for the new one (and the design-polish placeholder test with the owner's explicit OK).

## 6. How it works now

- Equipment: pick Not set / Free weights / Machine; a machine needs no brand; Not set shows no chip.
- Add set: Weight (BW switch) · × · Reps wheel · (Rest ~min on an earlier day) — Add set. BW on: "BW +" leads the field; tap it for "BW −". The next set starts as the last one (BW and sign).
- A set row: `1   20 kg × 10   ~3:00   ⋯`; a bodyweight set `10 kg + BW`. Tap the weight or the reps (or ⋯ → Edit): the row turns into fields under the columns; "+ Tags" opens the tags; Cancel / Save.
- Try it: `bin/rails db:migrate`, then `bin/rails server`; open an exercise of today's workout and a logged workout.

## 7. Tests and verification

- `bin/rails test`: 216 runs, 2830 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: 0 warnings. Impeccable detector (`--changed`): no findings.
- New or rewritten checks: optional equipment (Not set default, no chip, brand optional, sub-lists without Not set, the fold), bodyweight per set (switch, sign radios, saved signs, display, Edit, note keeps the mark), the rest clock (typed, unchanged keeps it, about stays about), the set row (columns, "×", Tags:), seeds round-trip a bodyweight set.
- Browser (headless Chrome, a copy of the dev database, port 3002): at 390 and 320 px — no horizontal overflow; titles, figures and Edit fields share their edges (measured); "×" midway (16 px each side at 390, 10 at 320) and level with the digits (measured from pixels); the BW sign flips without script; Add set and Edit layouts.
- The migration ran up, down and up again on the copy.
- **Not verified**: on a real phone (iOS wheels, keypad, focus rings), in Portuguese in the browser, on a wide desktop screen in detail, the migration on the owner's own database.

## 8. Every file changed (48)

Database
- `db/migrate/20261202100000_make_equipment_optional.rb` — new: optional equipment, `workout_sets.bodyweight`, data step.
- `db/schema.rb` — the migration's result.
- `db/seeds/data.yml` — bare `equipment: free_weights` lines removed.

Models
- `app/models/concerns/equipped.rb` — optional equipment, no bodyweight kind, brand optional.
- `app/models/workout_set.rb` — `WEIGHT_SIGNS`, `rest_clock`; bodyweight from its column.
- `app/models/workout_summary.rb` — top weight skips bodyweight sets.
- `app/models/workout_log_exercise.rb` — comment.

Controllers and helpers
- `app/controllers/workout_sets_controller.rb` — `weight_with_sign`, `rest_from_clock`, params.
- `app/helpers/lifts_helper.rb` — chip hidden when not set, "10 kg + BW", `reps_options`.
- `app/helpers/application_helper.rb` — `rest_text` "2:15" / "~3:00".

Views
- `app/views/workout_sets/_weight_field.html.erb` — new shared weight field.
- `app/views/workout_sets/_form.html.erb` — Add set row.
- `app/views/workout_sets/_set.html.erb` — set row, Edit row, tags row, actions row.
- `app/views/workout_sets/_table.html.erb` — header with the × column.
- `app/views/shared/_equipment_fields.html.erb` — Not set, fold, section wrapper.
- `app/views/shared/_choices.html.erb` — `hide_label`.
- `app/views/shared/_exercise_picker.html.erb` — folded equipment.
- `app/views/exercises/_form.html.erb` — folded equipment.
- `app/views/workout_exercises/show.html.erb` — "Not set" in the folded row.

JavaScript
- `app/javascript/controllers/clock_input_controller.js` — new: "00:00" typing.
- `app/javascript/controllers/reveal_controller.js` — the fold row follows the pick.
- `app/javascript/controllers/row_edit_controller.js` — `is-editing`, saves wait while editing, focus fallback.
- `app/javascript/controllers/sign_controller.js` — removed.

Styles
- `app/assets/stylesheets/pages/_workout_log.scss` — set table, edit, weight field, wheels, alignment.
- `app/assets/stylesheets/components/_choices.scss` — Cardio hides the equipment section.

Seeds code
- `lib/seed_data/catalogue.rb`, `lib/seed_data/dumper.rb`, `lib/seed_data/loader.rb` — no default equipment; a set's bodyweight.

Locales
- `config/locales/home.en.yml`, `home.pt-BR.yml` — "Equipment (optional)".
- `config/locales/workout.en.yml`, `workout.pt-BR.yml` — weight field, rest, tags, reps texts.

Docs
- `CLAUDE.md`, `doc/Prompt/project-context.md` — rules and code map.
- `doc/Issues/Issues.md` — the issue moved to resolved; potential issues added.
- `doc/optional-equipment-set-editing.md` — this doc.

Tests
- `test/models/equipped_test.rb`, `test/models/workout_recording_test.rb`, `test/models/workout_summary_test.rb`, `test/lib/seed_data_test.rb`
- `test/integration/equipment_flow_test.rb`, `exercises_flow_test.rb`, `logging_flow_test.rb`, `rest_timer_flow_test.rb`, `set_tags_flow_test.rb`, `accounts_flow_test.rb`, `cardio_flow_test.rb`, `design_polish_flow_test.rb`

## 9. Known gaps

- **Run `bin/rails db:migrate` after merging, not before**: the branch's code needs the migration, and `master`'s code cannot read the NULL equipment it writes. Both folders share the dev database.
- **The copy database** `fitness_app_optional_equipment` (with the admin's password changed to `checkpass123`) is left for the owner to drop: `dropdb fitness_app_optional_equipment`.
- **"10 kg − BW"** for an assisted set reads, as arithmetic, "10 minus bodyweight" (the owner's chosen wording).
- **Reps start at 1**: a failed attempt (0 reps) can no longer be picked for a new set.
- **Long weights with BW on**: at 390 px a five-character weight ("102.5") is slightly clipped in the Edit field; under 7rem the sign drops its "BW" word.
- **320 px phones**: Add set on an earlier day puts its rest on a second line; the "×" sits 10 px from each figure.
- **Wheels are 38 px wide**, under the app's 44 px touch rule; the Cancel/Save buttons are 38 px tall.
- **Wide screens**: the weight column takes the spare width, so the weight sits far from the set number.
- Not checked on a real phone or in Portuguese in the browser.
- The open issue "editing equipment from a logged exercise should only change that exercise" (Issues.md, Exercises, second item) is not part of this branch.

Moved in `doc/Issues/Issues.md`: the equipment-optional issue to "Issues resolved". Potential issues added: see that file's "Potential issues" (from `optional-equipment-set-editing`).
