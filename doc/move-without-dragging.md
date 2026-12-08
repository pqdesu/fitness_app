# move-without-dragging

## 1. Summary

Exercises on the split page and on a workout day could only be reordered, or moved between "In this workout" and "Still to do", by dragging, so a keyboard or screen-reader user could not do it at all. Every drag now has buttons that show only when Tab reaches them: Move up, Move down, Take out of the workout and Add to the workout. A finger sees the rows exactly as before. After a press, the page comes back with the focus on that row's buttons.

Tested:
- `bin/rails test`: 233 runs, 0 failures; rubocop and brakeman clean.
- Checked in Chrome inside a 390 px frame, by pressing each button.

## 2. Timeline

1. The owner picked "Move without dragging" as fix 1 of the 16 issues left by the audit (`trim-potential-issues`).
2. In plan mode the owner chose between two looks: **hidden until focused**, or a ⋯ menu on every row. They chose hidden until focused, so their phone looks the same and the existing tests stay as they are. The plan was approved.
3. The helper, views, CSS, locales and tests were built. In the browser two things came up and were fixed:
   - On the split page a rule made every button in a row a 44px square, which squeezed "Move up" onto two lines.
   - After a press, focus was lost to the top of the page. A small script now gives it back to the row.
4. The owner tried it on the worktree server, then asked to finalize it and move on to the next issue.

## 3. Starting point

- **Split page** (`splits/show`): each planned row had a drag handle (`sortable_controller.js`) and an × to remove it. "The ↑ ↓ arrows were removed by the owner's choice"; a test still checks that `.move-buttons` is absent.
- **Workout day** (`workout_days/show`):
  - "In this workout" rows were dragged to reorder.
  - A planned row was dragged back to "Still to do" to leave the workout.
  - A row still to do was dragged in to join it.
  - A test checks that these rows have no ⋯ menu, and that an added row has a visible ×.
- **Logged workout** (`workout_logs/show`): already has Move up / Move down in each row's ⋯ menu.
- **Server side:** everything a button needs was already there.
  - `Positioned#move!` accepts `"up"` and `"down"`.
  - `PATCH /workout_exercises/:id/move` and `PATCH /workout_log_exercises/:id/move` take `to`.
  - The drag already uses `POST /workout_days/:id/workout_log_exercises?workout_exercise_id=` to add a row and `DELETE /workout_log_exercises/:id` to take one out.

## 4. Changes

### `ActionsMenuHelper#row_moves` (`app/helpers/actions_menu_helper.rb`)

A new helper beside `actions_menu`:

```ruby
def row_moves(name, up_path: nil, down_path: nil, &extra)
  buttons = { "arrow-up" => [up_path, "move_up"], "arrow-down" => [down_path, "move_down"] }.filter_map do |icon, (path, key)|
    next unless path

    label = safe_join([icon_tag(icon), t("actions_menu_helper.#{key}")], " ")
    button_to(path, method: :patch, class: "btn btn-light btn-sm") { label }
  end
  buttons << capture(&extra) if extra
  return if buttons.empty?

  tag.div(safe_join(buttons), class: "row-moves visually-hidden-focusable", role: "group",
                              aria: { label: t("actions_menu_helper.moves_for", name:) })
end
```

- A path left out (the first row's "up", the last row's "down") draws no button.
- The block adds a row's other moves (Take out, Add to the workout).
- The group is named "Move Squat", so a screen reader announces which row its buttons belong to.
- At first the keywords were `up:` and `down:`; rubocop's `Naming/MethodParameterName` wants at least 3 characters, so they became `up_path:` and `down_path:`.

### Split page (`app/views/splits/show.html.erb`)

- `planned.each` became `each_with_index`.
- After the ×, each row renders `row_moves` with:
  - `move_workout_exercise_path(we, to: "up")` unless it is first;
  - `to: "down"` unless it is last.
- `WorkoutExercisesController#move` was not changed: it already lights the row (`flash[:moved]`) and returns to the day's card.

### Workout day (`app/views/workout_days/show.html.erb`, `_planned_exercise.html.erb`)

**"In this workout"**
- `@in_workout.each_with_index`.
- Each row gets the up and down paths `move_workout_log_exercise_path(entry, workout_day_id:, date:, to:)`. These are the same params as its `data-sortable-url`, so the move returns to this exact page through `redirect_back_or_to`, like a drop.
- A **planned** row's group also has "Take out of the workout": DELETE `workout_log_exercise_path(entry, workout_day_id:, date:)`, the drag-back path. Its form carries `turbo_confirm: remove_confirm` only when the row has sets, exactly as `data-sortable-confirm` does for the drag. It stays on the plan and appears in "Still to do".
- An **added** row keeps its visible × and gets only up and down: it cannot go to the plan's card, as with the drag.

**"Still to do"** (not on a day to come)
- Each row's group has "Add to the workout": POST to the drag-in path (`workout_day_workout_log_exercises_path(@workout_day, date:, workout_exercise_id:)`) without `to`, so it joins last.
- Its form carries `data-alert-when-paused="add"`, so a paused workout timer asks Keep paused / Resume, as the picker's Add does.

**`_planned_exercise`**
- Takes an optional `moves` local and renders it at the end of its `<li>`.

**A day to come** has no workout, so its rows get no group.

### Focus after a move (`app/javascript/row_moves.js`, `application.js`, `config/importmap.rb`)

Each move reloads (morphs) the page, and focus fell back to `<body>`, so a keyboard user had to Tab from the top again.

- On `turbo:submit-start` from inside a `.row-moves`, the script stores the group's name and the pressed button's text in `sessionStorage`.
  - It uses `turbo:submit-start` rather than `submit` because it fires only once a confirm was accepted and the request really goes.
- On `turbo:load` and `turbo:morph` it finds the group with that name and focuses the same button if it is still there, else the first one.
  - After Take out, the row's group is now in "Still to do", with "Add to the workout".
- Only these buttons store anything, so a drag on the phone never brings the hidden group into view.
- It is pinned and imported like `back_trail.js` and `bottom_nav.js`.

### CSS

`app/assets/stylesheets/components/_lists.scss`:

```scss
.list-rows li:has(> .row-moves) { flex-wrap: wrap; }
.row-moves:focus-within { flex-basis: 100%; display: flex; flex-wrap: wrap; gap: .5rem; }
.row-moves .btn { white-space: nowrap; }
```

- Hidden, the group is Bootstrap's clipped 1px box and does not move the row.
- Focused, it takes a line of its own under the row.
- The wrap is limited to rows that have a group, so other lists keep their layout.

`app/assets/stylesheets/pages/_splits_cards.scss`: `.day-plan .list-rows li .btn` (a 44px square for the ×) became `> form .btn`. Only the ×, the row's own form, is square; the move buttons keep their text width.

### Locales (both languages, same keys)

| File | Key | English | Portuguese |
|---|---|---|---|
| `helper_texts.{en,pt-BR}.yml`, `actions_menu_helper` | `move_up` | Move up | Mover para cima |
| | `move_down` | Move down | Mover para baixo |
| | `moves_for` | Move %{name} | Mover %{name} |
| `plan.{en,pt-BR}.yml`, `workout_days.show` | `take_out` | Take out of the workout | Tirar do treino |
| | `add_in` | Add to the workout | Adicionar ao treino |

### `CLAUDE.md`

The "Drag and drop" line of the code map now says every drag has these hidden-until-focused buttons, and where they live.

## 5. Decisions

- **Hidden until focused rather than a ⋯ menu** (owner's choice). The menu would have been visible to everyone and would have meant changing the test that says workout-day rows have no ⋯ menu.
- **The same endpoints as the drag**, so the buttons and the drag can never behave differently (where a row goes, what asks first, where the page returns). No controller or model changed.
- **Add to the workout joins last** (no `to`), as a new exercise does everywhere else.
- **No Move up / Move down in "Still to do"**: its order is the plan's (`sortable-sort-value=false`), changed only on the split page.
- **Focus kept on the row by a script**, added after the browser check showed it lost. The alternative was an `autofocus` set from `flash[:moved]`. That flash is also set by a drag, so it would have shown the hidden group to a phone user after every drop.
- **Rows found by the group's name.** An exercise is on a workout day once and in a logged workout once (`CLAUDE.md`), so the name is unique within the page's lists.

## 6. How it works now

On the split page or a workout day, press Tab. When the focus reaches a row's group, its buttons show on a line under the row:
- **Move up / Move down**: reorder. The first row has no up and the last no down.
- **Take out of the workout** (planned row in "In this workout"): the row goes back to "Still to do"; it asks first when it has sets.
- **Add to the workout** (row still to do): the row joins the workout last; a paused timer asks first.

The page returns in place with the moved row lit up and the focus on that row's buttons. With a finger or a mouse nothing has changed; dragging works as before.

## 7. Tests and verification

New tests in `test/integration/reorder_flow_test.rb` (the existing ones unchanged):
- "the plan's rows have Move up and Move down for the keyboard, hidden until focused": the groups, the missing up and down at the ends, the PATCH method, and a move that reorders the plan.
- "a workout day's rows have the drag's moves for the keyboard: up, down, out of and into the workout": the paths with `workout_day_id` and `date`, the confirm only with sets, no take-out on an added row, Add to the workout with `data-alert-when-paused`, and the order after a move up, a take-out and an add.
- "a workout day still to come has no moves to make".

Results:
- `bin/rails test`: 233 runs, 2982 assertions, 0 failures.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: 0 warnings.

In the browser (server from the worktree on port 3001, Chrome; the window would not resize, so the pages were loaded in a 390 px frame):
- Split page: the group shows on its own line when focused, with no sideways scroll. The × is still 44×44. Move up then Move down put the plan back, and the focus came back to the row's "Move down".
- Workout day (the seeded account's Monday Upper, 2026-12-07):
  - Move up and Move down kept the page and the focus.
  - Add to the workout then Take out of the workout on "Curl" returned it to "Still to do", with the focus moving between its buttons.
  - Take out on a row with sets opened the app's confirm box; Cancel kept the row.
- Rows with no focus look as before.

Not verified:
- with a real screen reader (VoiceOver, TalkBack);
- on a phone with an external keyboard;
- in Portuguese in the browser (the keys are checked by `locale_keys_test.rb`).

The development data used for the check was put back. Monday's logged exercises and the Upper plan now have their `position` numbered, in the same order as before.

## 8. Every file changed (17)

- **Code:**
  - `app/helpers/actions_menu_helper.rb`: `row_moves`.
  - `app/javascript/row_moves.js`: new; gives the focus back to the row after a move.
  - `app/javascript/application.js`: imports `row_moves`.
  - `config/importmap.rb`: pins `row_moves`.
- **Views:**
  - `app/views/splits/show.html.erb`: Move up / Move down on each planned row.
  - `app/views/workout_days/show.html.erb`: moves, Take out and Add to the workout.
  - `app/views/workout_days/_planned_exercise.html.erb`: renders an optional `moves` local.
- **Styles:**
  - `app/assets/stylesheets/components/_lists.scss`: the group's own line when focused.
  - `app/assets/stylesheets/pages/_splits_cards.scss`: the 44px square only for the row's ×.
- **Locales:**
  - `config/locales/helper_texts.en.yml`, `helper_texts.pt-BR.yml`: `move_up`, `move_down`, `moves_for`.
  - `config/locales/plan.en.yml`, `plan.pt-BR.yml`: `take_out`, `add_in`.
- **Tests:** `test/integration/reorder_flow_test.rb`: three tests.
- **Docs:**
  - `CLAUDE.md`: the code map's drag and drop line.
  - `doc/Issues/Issues.md`: the issue moved to "Issues resolved".
  - `doc/move-without-dragging.md`: this document.

## 9. Known gaps

- Every row now has two or three more Tab stops, so tabbing through a long plan takes longer. Skipping them needs a roving focus (arrow keys inside a list), which was not built.
- The logged workout's page keeps its ⋯ menu (unchanged).
- Not tried with a screen reader.

Items moved in `doc/Issues/Issues.md`: "Moving exercises without dragging" (potential issues, Exercise page) went to "Issues resolved", Exercise page. No potential issue was added: the gaps above are not bugs.
