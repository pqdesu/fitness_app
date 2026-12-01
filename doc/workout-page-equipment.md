# Workout page equipment

## 1. Summary

This branch fixes both issues listed under "Workout page" in `doc/Issues/Issues.md`:

1. **The machine lists said the same thing twice.**
   - Types of machine are now Plate loaded, Pin loaded, **Smith** and Cable. "Smith machine" is no longer a machine, "Cable crossover" is now "Crossover", and "Preacher curl" was added.
   - Free weights take a second pick, **the machine they are used on**: Bench or Squat rack ("Barbell · Squat rack"). This is a new catalogue kind, offered only with free weights.
   - Under the machine pills, an **"Add a machine"** link opens the Equipment page on Machines.
   - A migration moves the lifts and catalogue rows that had the old names.
2. **The pressed item in a ⋯ menu was a square bar** inside a rounded menu. It is now a rounded pill, inset from the menu's edge, in every menu (the user menu too).

State: the whole test suite passes (211 runs, 0 failures). Rubocop reports no offenses and brakeman no warnings. The migration ran on the development database. The pages were checked at 390 px in headless Chrome. Not run on Heroku, and not tried on a real phone.

## 2. Timeline

1. **"Use the skill investigate-issue and check the workout page 2 issues listed there."**
   - I read the "Workout page" section of `Issues.md` from `master` (the checkout was on `master`'s commit, `76f13f9`) and traced both issues, without changing anything.
   - **Machines:** the catalogue's machine list (`db/seeds/standard.rb`) mixed rack types ("Smith machine", "Cable crossover") with movements. Free weights had only one name slot (`equipment_name`), so "Barbell in a squat rack" could not be stored. The deploy seed only adds, so old rows would stay on the server.
   - **Highlight:** Bootstrap 5.3.8 draws `.dropdown-item` with `border-radius: var(--bs-dropdown-item-border-radius, 0)`, and the menu has `$dropdown-padding-x: 0`. The pressed (`:active`) blue fill was therefore a square bar from edge to edge.
2. **Owner's first answers:**
   - Bench and Squat rack are machines, but for free weights only, reusing what exists.
   - "Cable crossover" becomes "Crossover".
   - Asked what I meant by pulldown and row becoming machines. I explained that the machine list already holds names that read like exercises (Lat pulldown, Seated row…).
3. **Owner's second answers:**
   - Bench and Squat rack show **only** under free weights.
   - Double info is fine, as long as the label sits muted under the exercise name (it already does), so no machine is removed.
   - The free weight and its machine are **two separate fields** (Dumbbell + Bench).
   - "Curl" meant a **Preacher curl** machine. Leg press and Pec deck stay.
   - New: "make so I can add more machine names".
4. **Plan mode.** Two more questions:
   - adding machines: **a link to the Equipment page** (over typing a new machine in the form);
   - Smith: **becomes a type**, and "Smith machine" leaves the machines.

   The plan was approved.
5. **Implementation.**
   - The session's branch `claude/workout-page-issues-b25414` was renamed `workout-page-equipment`.
   - Tests were written first. Then came the migration, the model, the form, the seeds, the locales and the menu style.
6. **The phone-width check found one layout bug.** "Add a machine" sat on the same line as the "Machine brand" label. It is now on its own line.
7. **One old test contradicted the request.**
   - `test/tasks/standard_task_test.rb` expected the machine types without Smith.
   - Following CLAUDE.md, I asked before changing it, and the owner said **"Yes, update it"**.
   - It now expects `Cable, Pin loaded, Plate loaded, Smith`.
8. **"finalize it"**: this doc, `Issues.md`, commit, push.

## 3. Starting point

- **Catalogue** (`EquipmentItem`, kinds `free_weights`, `machine`, `machine_type`):
  - machines: Smith machine, Chest press, Pec deck, Shoulder press, Lat pulldown, Seated row, Leg press, Leg extension, Leg curl, Hack squat, Cable crossover;
  - types: Plate loaded, Pin loaded, Cable.
- **A lift's equipment** (`exercises`, `workout_exercises`, `workout_log_exercises`, through `Equipped`) had four columns: `equipment`, `equipment_name`, `machine_type`, `machine_brand`.
  - A free weight lift could name only its free weight. `machine_type` and `machine_brand` were cleared off anything that is not a machine.
- **The form** (`shared/_equipment_fields`) showed the free weight pills under Free weights, and the type, machine and brand under Machine.
- **New machines** could be added on Account → Equipment (`/admin/equipment`), but nothing linked there from the form.
- **Menus:** square pressed highlight, as described above.

## 4. Changes

### 4.1 A catalogue kind for the machines free weights use

`app/models/equipment_item.rb`:

```ruby
KINDS = { "free_weights" => "Free weights", "free_weight_machine" => "Machines for free weights",
          "machine" => "Machines", "machine_type" => "Machine types" }.freeze
```

Why: it reuses the whole catalogue. The Equipment page draws a card per kind, so a fourth card, "Machines for free weights", appears with no view change. The add form's kind pills come from `KINDS`. `name_pt` translates the names, and `equipment_names(kind)` feeds the pills. A user can add an incline bench there.

Locales, en and pt-BR:
- `plan.*.yml` `admin.equipment_items.index.kinds.free_weight_machine`: "Machines for free weights" / "Máquinas para peso livre".
- `flash.*.yml` `...create.kinds.free_weight_machine`: the same in lower case, for the "added to" notice.

### 4.2 The lift's new column

Migration `db/migrate/20261201120000_add_free_weight_machine_and_tidy_equipment.rb` adds `free_weight_machine` (string, nullable) to `exercises`, `workout_exercises` and `workout_log_exercises`.

`app/models/concerns/equipped.rb`:
- `ATTRIBUTES` gains `free_weight_machine`. That one change carries it through:
  - the four controllers' `params.expect` (`WorkoutExercisesController`, `WorkoutLogExercisesController`, `ExercisesController`, `ExercisePicker`);
  - `copy_equipment_from`, so a logged entry takes the plan's pick and a new lift takes the exercise's;
  - the seed loader's `equipment_attributes`.
- A length validation of 60, like the other names.
- `normalize_equipment` keeps it squished on free weights and clears it otherwise:

  ```ruby
  self.free_weight_machine = equipment == "free_weights" ? free_weight_machine.to_s.squish.presence : nil
  ```
- `equipment_label` for free weights:

  ```ruby
  # before
  when "free_weights" then translate.call(equipment_name || EQUIPMENT["free_weights"])
  # after
  when "free_weights"
    [equipment_name || EQUIPMENT["free_weights"], free_weight_machine].compact.map(&translate).join(" · ")
  ```

  This gives "Dumbbell", "Dumbbell · Bench" or "Free weights · Squat rack". Each part is translated through `name_text`, so Portuguese reads "Halter · Banco".

`lib/seed_data/dumper.rb` writes `free_weight_machine` for exercises and lifts. `Merge.compact` drops it when empty, so `data.yml` does not grow for lifts without one.

### 4.3 The form

`app/views/shared/_equipment_fields.html.erb`:
- In the Free weights panel, under the free weight pills, a second folded pill row labelled "Machine" (the existing `.machine` key), on `:free_weight_machine`, with "Not set" first.
- The `pills` lambda keeps offering a name no longer in the catalogue while the lift has it. It now maps both `machine_type → machine` and `free_weight_machine → free_weights`, so that rule also works for the new field:

  ```erb
  equipment = { "machine_type" => "machine", "free_weight_machine" => "free_weights" }.fetch(kind, kind)
  names |= [object[field]] if object[field].present? && object.equipment == equipment
  ```
- In the Machine panel, after the machine pills, a small link:

  ```erb
  <%= link_to t(".add_machine"), admin_equipment_items_path(kind: "machine"), class: "small d-block mt-2" %>
  ```

  "Add a machine" / "Adicionar uma máquina", in `home.*.yml`. It is `d-block` because, as an inline link, it shared a line with the "Machine brand" label (seen at 390 px).

`app/controllers/admin/equipment_items_controller.rb#index` opens its add form on the kind given, if it is one of `KINDS`:

```ruby
@item = EquipmentItem.new(kind: params[:kind].presence_in(EquipmentItem::KINDS.keys) || "free_weights")
```

### 4.4 The standard catalogue

The deploy runs `db/seeds/standard.rb`, and `db/seeds/data.yml` feeds `db:seed`. Both now list:

- `free_weight_machine`: Bench (Banco), Squat rack (Rack de agachamento)
- `machine`:
  - removed "Smith machine";
  - "Cable crossover" → "Crossover";
  - added "Preacher curl" (Rosca Scott);
  - the other ten are unchanged.
- `machine_type`: added Smith (Smith), so Plate loaded, Pin loaded, Smith, Cable.

`data.yml` had to change too, or `db:seed` would bring "Smith machine" and "Cable crossover" back.

### 4.5 The data migration

Both seeds only add, so the migration tidies what is already there, in SQL like `20261128100000_move_calves_to_legs.rb`:
- In the three lift tables:
  - `equipment_name` "Cable crossover" → "Crossover";
  - a machine lift on "Smith machine" gets `machine_type` "Smith" (unless it already had a type) and loses the name.
- Catalogue:
  - "Smith machine" is deleted;
  - "Cable crossover" is renamed "Crossover", or deleted if a "Crossover" row already exists (names are unique per kind).
- `down` removes the column only. Which lifts had the old names is not kept.

### 4.6 The rounded menu highlight

- `app/assets/stylesheets/config/_bootstrap_variables.scss`: `$dropdown-padding-x: .375rem;`. The items sit 6px inside the menu, so the highlight never touches its edge.
- `app/assets/stylesheets/components/_actions_menu.scss`: a top-level rule.

  ```scss
  .dropdown-menu { --bs-dropdown-item-border-radius: #{$border-radius}; }
  ```

  Bootstrap 5.3.8 has no Sass variable for an item's radius, only this CSS variable (default 0). `$border-radius` is the 14px control radius of the app's three radii. The rule is outside `.actions-menu`, so the navbar's user menu is rounded too.

### 4.7 CLAUDE.md

The Equipment line of the code map now describes the free weight machine, the machine types and "Add a machine".

## 5. Decisions

- **The machine a free weight uses is a new catalogue kind, not the `machine` kind with a flag.** The owner wanted Bench and Squat rack only under free weights, reusing what exists.
  - A kind of its own needs no new column on `equipment_items` and no new admin UI.
  - Rejected: listing them as machines and filtering by a hard-coded name list. Users could not add their own.
- **A new lift column `free_weight_machine`.** A lift has one name slot, already holding "Barbell".
  - Rejected: reusing `machine_type` for free weights. The same column would mean two things.
- **Smith becomes a type and leaves the machines.** This is the owner's choice from two options, and it follows the original issue text.
- **No machine was removed except Smith machine.** The owner said the double info is fine, because a lat pulldown can be done on a lat pulldown machine or a wide pulldown machine.
- **New machines through a link to the Equipment page.** This is the owner's choice from three options (typing one in the form, a link, or nothing). It is the smallest change, but it leaves the form (see Known gaps).
- **The label stays where it was**, muted under the exercise name. The owner asked for exactly that, and it was already the case on the workout day rows, the exercise page and the logged workout cards.
- **The data migration lives in the schema migration**, like `move_calves_to_legs`, so it runs before `seed:standard` in the Procfile's release.
- **Not done:** resetting Bootstrap's grey `:hover`/`:focus` on menu items for touch screens. The menu closes on a tap, and the issue was the shape.
- **Assumption:** the Portuguese names ("Banco", "Rack de agachamento", "Rosca Scott", "Máquinas para peso livre") are my translations. The owner did not give them.

## 6. How it works now

- **Equipment form** (exercise page → Equipment, a logged exercise's Edit page, "Add exercises" → Create your own, an exercise's Edit page):
  - Free weights: "Free weight" pills (Dumbbell, Barbell…), then "Machine" pills (Not set, Bench, Squat rack).
  - Machine: "Type of machine" (Plate loaded, Pin loaded, Smith, Cable), "Machine" (the 11 machines), the "Add a machine" link, then "Machine brand".
  - Bodyweight: nothing more.
- **Switching kind:** a lift switched from free weights to a machine or bodyweight loses its free weight machine. A machine lift switched to free weights loses its type and brand, as before.
- **Label:** "Barbell · Squat rack" under the exercise name, in the folded Equipment row, and on logged workout cards.
- **Equipment page** (`/admin/equipment`): four cards (Free weights, Machines for free weights, Machines, Machine types). `?kind=machine` opens the add form on Machines.
- **Menus:** a pressed or focused item is a rounded pill inset from the menu's edge.

To try it: `bin/rails db:migrate`, `bin/rails seed:standard`, then `bin/rails server -p 3001` from the worktree, and open an exercise's Equipment row.

## 7. Tests and verification

New tests:
- `test/integration/equipment_flow_test.rb`, "a free weight lift also picks the machine it is done on, and a machine lift links to add a machine":
  - the Equipment page's fourth card;
  - `?kind=machine` preselecting Machines;
  - the free weight machine pills only in the Free weights panel;
  - the "Add a machine" link;
  - saving Dumbbell + Squat rack, reading "Dumbbell · Squat rack", the pill checked on reload;
  - the field cleared when the lift becomes a machine.
- `test/models/equipped_test.rb`, "a free weight reads with the machine it is done on, and only free weights keep that machine": the label with and without a free weight, squishing, and clearing on bodyweight.

Changed test (asked first, owner agreed): `test/tasks/standard_task_test.rb` expects Smith among the machine types.

Results:
- `bin/rails test`: 211 runs, 2677 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: no warnings.
- `bin/rails db:migrate` on the development database (shared with `master`). Then `bin/rails seed:standard`, and the catalogue read back as Bench, Squat rack / the 11 machines with Crossover and Preacher curl / Cable, Pin loaded, Plate loaded, Smith. No "Smith machine" or "Cable crossover" is left.
- Headless Chrome at 390 px, from a server on port 3001 with a throwaway user (deleted afterwards):
  - the exercise page's Equipment form with Free weights (Barbell + Squat rack) and with Machine;
  - the Equipment page with a ⋯ menu open and its first item active. The computed `border-radius` of a menu item is 14px.

Not verified:
- the migration on Heroku;
- a real phone;
- the Portuguese texts on screen (only the locale key test).

## 8. Every file changed (23)

App:
- `app/models/equipment_item.rb`: the `free_weight_machine` kind.
- `app/models/concerns/equipped.rb`: the new attribute, its validation, normalising and label.
- `app/views/shared/_equipment_fields.html.erb`: the free weight machine pills and the "Add a machine" link.
- `app/controllers/admin/equipment_items_controller.rb`: `?kind=` preselects the add form's kind.
- `app/assets/stylesheets/config/_bootstrap_variables.scss`: menu side padding.
- `app/assets/stylesheets/components/_actions_menu.scss`: rounded menu items.

Locales:
- `config/locales/plan.en.yml`, `config/locales/plan.pt-BR.yml`: the kind's card title.
- `config/locales/flash.en.yml`, `config/locales/flash.pt-BR.yml`: the kind in the "added" notice.
- `config/locales/home.en.yml`, `config/locales/home.pt-BR.yml`: "Add a machine".

Database and seeds:
- `db/migrate/20261201120000_add_free_weight_machine_and_tidy_equipment.rb`: the column and the renames.
- `db/schema.rb`: the new columns and version.
- `db/seeds/standard.rb`: the new standard lists.
- `db/seeds/data.yml`: the same lists for `db:seed`.
- `lib/seed_data/dumper.rb`: writes the new field.

Tests:
- `test/integration/equipment_flow_test.rb`: new flow test.
- `test/models/equipped_test.rb`: new model test.
- `test/tasks/standard_task_test.rb`: Smith among the types (owner agreed).

Docs:
- `CLAUDE.md`: the Equipment line.
- `doc/Issues/Issues.md`: the two issues moved to resolved, and four potential issues added.
- `doc/workout-page-equipment.md`: this doc.

## 9. Known gaps

- **"Add a machine" leaves the form.** Picks not saved yet are lost. This was the owner's choice.
- **The tapped menu item may stay grey on a touch screen** (Bootstrap's hover and focus are not reset for menu items). The menu closes on the tap, so it should not show. Not checked on a phone.
- **The migration has not run on Heroku.** It matches the exact names "Cable crossover" and "Smith machine". A row renamed by hand keeps its name.
- **Two names for one bar** (EZ bar and W Bar, from `workout-page-fixes`) are untouched.
- **The Equipment page's intro text** ("a free weight, or a machine and its type") does not mention the machines for free weights.

`doc/Issues/Issues.md` changes:
- Moved to "Issues resolved" → Workout page: both "Workout page" issues (the machine lists and the square highlight), with a "Fixed on `workout-page-equipment`" note.
- Potential issues added:
  - Exercise page: "Add a machine" leaves the equipment form; a tapped menu item may stay grey on a phone; the free weight machine not seen on a real phone.
  - General: the equipment renames not yet run on Heroku.

`doc/Features/Features.md` is untouched: no feature in it is finished by this branch.
