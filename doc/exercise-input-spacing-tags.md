# Add set: spaced fields, folded tags, the reps word inside its box, the rest timer beside Reps

Branch: `exercise-input-spacing-tags` (created as `claude/exercise-input-spacing-tags-41763c`; renamed for a clean name).

## 1. Summary

Four changes to the Add set form, which sits on the exercise page (`workout_exercises#show`) and on each exercise card of a logged workout (`workout_logs#show`). All of them came from the owner using the app at the gym:

- **More space between Weight, "×" and Reps.** The gap went from 8px to 16px.
- **The set tags are folded** behind a "Show tags" / "Hide tags" row under Add set. To pick a tag you open the fold, then tap the tag. The fold starts open when a tag is already ticked (the account's automatic Warm-up on an exercise's first set), so a ticked tag is never hidden.
- **The "reps" word stays inside the reps box.** Before the first set, the reps wheel reads "reps" and was too narrow for the word. That one wheel is now as wide as the word.
- **The rest timer sits at the right end of the Weight × Reps row.** "Rest" is above it, like the fields' titles, and its button is level with their boxes. Idle it is "⏱ Start". While it runs, the button is the clock with a stop square ("■ 1:23"), and a tap stops it. Once stopped it shows the time ("2 min 15 s"). Where the row is too narrow (a container under 20rem: phones under about 384px wide), it keeps its own row above the fields, as before.

State: `bin/rails test` 216 runs, 2838 assertions, 0 failures; `bundle exec rubocop` no offenses. Checked in headless Chrome (the Chrome installed in WSL, driven over CDP) at 390px and 320px, in English and Portuguese. Not tried on a real phone.

## 2. Timeline

1. **"Investigate this UI issue"**: the owner sent a phone screenshot of the exercise page. Weight and reps sat too close together, and they asked for the fields to be spread out and the tags to fold ("I want to open the tags section and then choose one").
   - Traced the cramped row to `.set-fields { gap: .5rem }` and the always-open tags to `.set-tag-choices` in `workout_sets/_form`.
   - Planned in plan mode, as CLAUDE.md asks; the owner approved the plan.
   - Built it: tests first, then the view, the styles, the locales and CLAUDE.md.
   - Renamed the branch from `claude/exercise-input-spacing-tags-41763c` to `exercise-input-spacing-tags`.
   - Checked it in headless Chrome at 390px and 320px: open, close, tick a tag, add a set.
2. **"What is the server? And also fix the reps text issue"**:
   - Explained that the server is a Rails development server run from the worktree on port 3001.
   - Fixed the "reps" placeholder that stuck out of its wheel (noted at the end of step 1). `test/integration/design_polish_flow_test.rb` pins the word "reps", so the word stays and the box widens instead.
3. **"Make the rest button sit on the right side of the exercise page since there is space"**:
   - Asked where it should go, with two options: right of Reps, or its own row aligned right. The owner chose right of Reps, with a shorter "Start" button and the running clock in the same spot, a size smaller.
   - Built it, measured the alignment in the browser and checked every state.
4. **"Finalize it"**: this doc, the commit, the push and the pull request.

## 3. Starting point

- `app/assets/stylesheets/pages/_workout_log.scss`: `.set-fields { display: flex; flex-wrap: wrap; align-items: flex-end; gap: .5rem; }`. That is 8px between the weight box, the "×" and the reps wheel, so on a phone the three read as one cramped block.
- `app/views/workout_sets/_form.html.erb`: after the Add set button, `.set-tag-choices` listed every set tag as a pill, always open. With the owner's six tags (1 Partial, 2 Partials, Assisted, Drop set, Superset, Warm-up) that is two rows of pills under every Add set.
- The reps wheel (`select.wheel-select`, 2.375rem wide, made for two digits) shows a blank option "reps" before the first set. The word was wider than the box and stuck out of both sides.
- `workout_sets/_rest_timer` was rendered on its own row above the form: "⏱ Start rest" idle; "⏱ Rest 1:23 [■ Stop]" running, with the clock at `$fs-clock` (36px); "⏱ Rest 2 min 15 s · goes with set 3" once stopped. With a set recorded, the right end of the Weight × Reps row (about 105px at 390px wide) was empty.

## 4. Changes

### 4.1 Wider gap between the fields

`_workout_log.scss`:

```scss
// before
.set-fields { display: flex; flex-wrap: wrap; align-items: flex-end; gap: .5rem; }
// after: .5rem between wrapped lines, 1rem between the fields
.set-fields { display: flex; flex-wrap: wrap; align-items: flex-end; gap: .5rem 1rem; }
```

- Measured in the browser: 16px from the weight box to the "×", and 16px from the "×" to the reps box.
- A set's Edit row is a table with its own column widths and is not touched.

### 4.2 Tags folded behind "Show tags"

`_form.html.erb`, the tags block:

```erb
<% tags_open = warm_up_first && set_tags.any?(&:warm_up?) %>
<div class="col-12">
  <%= render "shared/list_toggle", target: "tags_#{suffix}", label: "tags", open: tags_open %>
  <%= tag.div id: "tags_#{suffix}", class: class_names("collapse", show: tags_open) do %>
    <div class="set-tag-choices pt-1" role="group" aria-label="…">
      … the same check boxes and pills as before …
    </div>
  <% end %>
</div>
```

- It reuses `shared/_list_toggle`, the "Show … / Hide …" row with a chevron that the Home page already uses. It opens a Bootstrap collapse, so no new JavaScript and no new styles.
- The pills stay inside the Add set form, so a tick is still sent with Add set.
- The collapse id carries the form's suffix (`tags_workout_exercise_<id>`, `tags_workout_log_exercise_<id>`). The logged workout page has one Add set per exercise, and each fold opens only its own tags.
- After Add set the page reloads and the fold is closed again.
- Locales: `shared.list_toggle.labels.tags` is "tags" in `home.en.yml` and "etiquetas" in `home.pt-BR.yml`.

### 4.3 The "reps" word inside its box

- `_form.html.erb`: the reps select gets `is-blank` when there is no last set, which is exactly when its blank "reps" option exists. The code is `class: class_names("form-select wheel-select", "is-blank": !last_set)`.
- `_workout_log.scss` adds `.form-select.wheel-select.is-blank { width: auto; padding-left: .625rem; padding-right: .625rem; }`, so the box is as wide as the word (54px instead of 38px).
- After the first set the form has a last set, so the wheel is narrow again.

### 4.4 The rest timer at the right end of Weight × Reps

**Why it is positioned by CSS and not placed inside the row.** Start and Stop are `button_to` forms. They cannot go inside the Add set form, because nested forms are invalid HTML and the browser drops them. `test/integration/rest_timer_flow_test.rb` also checks those forms inside `.rest-timer`. So the timer stays a sibling of the form, and both pages wrap the pair:

```erb
<div class="add-set">
  <%= render "workout_sets/rest_timer", … %>
  <%= render "workout_sets/form", … %>
</div>
```

This wrapper is in `workout_exercises/show.html.erb` and `workout_logs/show.html.erb`.

**`_rest_timer.html.erb`**, each state:

- **Idle:**
  - A title `<span class="form-label rest-title">Rest</span>`.
  - The button reads "⏱ Start", with `start` as a new locale key ("Start" / "Iniciar").
  - A visually hidden "Start rest" gives screen readers the full name, and the test still finds the text "Start rest".
- **Running:**
  - `data-rest-running` moved from the inner span to the `.rest-timer` div. `rest_alert_controller.js` reads it with `document.querySelectorAll("[data-rest-running]")`, so the place does not matter.
  - The PATCH button holds a stop square, a visually hidden "Stop rest" and the clock (`strong.rest-clock`, `data-controller="timer"`, unchanged), so a tap on the clock stops the rest.
- **Stopped:**
  - "Rest" then `<strong class="rest-value">2 min 15 s</strong>`, kept on one line in the source so the text still reads "Rest 2 min 15 s".
  - "goes with set N" is now `.rest-goes-with`, and the same text is the box's `title`.

**`_workout_log.scss`**, the new block after `.rest-timer`:

```scss
.add-set { position: relative; container: add-set / inline-size; }
.add-set .rest-button { display: inline-flex; align-items: center; gap: .25rem; height: 2.75rem; padding-left: .625rem; padding-right: .625rem; }
.add-set .rest-clock { font-size: $fs-num; }
.add-set .rest-value { font-size: $fs-body; }
.rest-timer .rest-title { margin-bottom: 0; }
@container add-set (min-width: 20rem) {
  .rest-timer { position: absolute; top: 0; right: 0; display: block; min-height: 0; margin: 0; text-align: right; }
  .rest-timer .rest-title { display: inline-block; margin-bottom: $form-label-margin-bottom; }
  .rest-timer form { display: flex; justify-content: flex-end; }
  .rest-value { display: block; line-height: 2.75rem; }
  .rest-goes-with { display: none; }
}
```

- **Alignment.** The rest timer is stacked exactly like the Reps column beside it: an inline-block `.form-label` title with its margin, then a 2.75rem box. Both columns are therefore 73.5px tall and end level with each other. Measured: the button and the weight and reps boxes all start at the same y and are 44px tall.
- **The first try did not line up.** It sized the timer to the weight field (title row, margin, box) and sat 4px high. The Reps column is the tallest one in the row, because its inline-block label adds a line box, and the row's boxes align to the bottom. The `$field-title-height` variable from that try was removed again.
- **Width.** The button keeps a 44px height. Its side padding and gap were trimmed so a 12:34 clock still leaves 5px beside the reps box at 390px.
- **Clock size.** In this spot the clock is `$fs-num` (22px) instead of `$fs-clock` (36px), so it fits the button. The cardio timer also uses `.rest-clock`, but outside `.add-set`, so it keeps 36px.
- **Narrow screens.** Under the 20rem container (phones under about 384px) the timer is a flex row above the fields, as before: "Rest ⏱ Start", "Rest ■ 1:23", or "Rest 2 min 15 s · goes with set 2".

### 4.5 Tests and CLAUDE.md

- `test/integration/set_tags_flow_test.rb`, assertions added (none changed):
  - The tag choices sit in a closed `.collapse` targeted by a `.toggle-days` button reading "Show tags".
  - With the automatic Warm-up the collapse has `show`, and the button has `aria-expanded=true`.
- `test/integration/rest_timer_flow_test.rb`, assertions added:
  - `.add-set > .rest-timer + form.set-form`.
  - `.rest-timer .rest-title` reads "Rest".
- `CLAUDE.md`:
  - The Set tags line says the pills are folded under "Show tags" and open when Warm-up starts ticked.
  - The Rest timer line says where the timer sits and how it looks.

## 5. Decisions

- **The fold reuses `shared/_list_toggle`** instead of a new "Tags" chip or a ⋯ menu. It is the app's existing fold, it is full width for a thumb, and it needs no new CSS or JS.
- **The fold starts open when Warm-up starts ticked.** Rejected: always closed, which would send a tag without the user seeing it. The cost is that with automatic Warm-up the first set of each exercise shows the tags open.
- **The fold closes after each Add set.** It is not remembered, because nobody asked for that.
- **The word "reps" was kept.** `design_polish_flow_test.rb:103` asserts the blank option reads "reps" (owner, 2026-12-02), and CLAUDE.md forbids changing a test just to suit the code. Widening the box was the change that did not touch that rule.
- **The rest timer placement was the owner's choice** (AskUserQuestion): right of Reps, over its own row aligned right.
- **CSS positioning instead of moving the buttons into the Add set form.** Putting them inside would have needed `form=` buttons, plus empty forms rendered elsewhere. It would also have broken `rest_timer_flow_test.rb`, which checks the forms inside `.rest-timer`. The wrapper and a container query change no behaviour, only placement.
- **A container query, not a media query.** The same partial sits in cards of different widths (the exercise page and a logged workout's card footers). The container's own width decides whether the row has room.
- **The running clock is the Stop button.** A separate "Stop" button would not fit in about 95px. The stop square on the clock says what a tap does.
- **"goes with set N" is hidden in the row.** It does not fit there. It is kept as the box's `title` and stays visible in the narrow fallback. *Assumption:* the owner reads the rest's effect from the set table's Rest column anyway.

## 6. How it works now

- **Exercise page, no set yet:** Weight [BW] · × · Reps ("reps" fits). Then the Add set button, then "Show tags ⌄". Tapping it shows the tag pills. Tick one, press Add set, and the set carries the tag.
- **After a set, today:** at the right end of the row, "Rest" over "⏱ Start". Tap it to start the rest. The button becomes "■ 0:00" and counts up; tap it to stop. "Rest" then shows the time, and the next set takes it, as before.
- **Earlier days:** unchanged. There is no rest timer; the typed "Rest (min)" wheel sits at the right end of the row.
- **A logged workout's page:** each exercise card's footer has the same layout.
- To try it, run a server from the branch (`bin/rails server -p 3001` in its checkout) and open an exercise at phone width.

## 7. Tests and verification

- `bin/rails test`: 216 runs, 2838 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 58 files, no offenses.
- Headless Chrome (WSL `/usr/bin/google-chrome` over CDP; the chrome-devtools MCP failed to connect this session), as a throwaway user created in the development database and deleted afterwards:
  - 390px: the gaps measured 16px and 16px.
  - Tags: closed by default, open with Hide tags; ticking "1 Partial" and adding a set put the chip on the set; the fold was closed after the reload.
  - The "reps" box at 390px and 320px: the word inside, no sideways scroll.
  - The rest timer at 390px:
    - Idle (gap to reps 21px), running at 0:05 (12px) and at 12:34 (5px), stopped (20px).
    - The button's top and height equal the boxes' (y 368, 44px).
  - 320px: the stopped state falls back to its own row above the fields.
  - Portuguese at 390px: "Descanso" over "⏱ Iniciar", 17px from reps; "Mostrar etiquetas".
- **Not verified:**
  - A real phone (iPhone Safari's container queries, the native wheel, thumb reach).
  - The logged workout page's card layout in the browser: same partials and wrapper, checked by tests only.
  - Desktop width.
  - A running rest of an hour or more ("1:00:00").

## 8. Every file changed (14)

- **Views**
  - `app/views/workout_sets/_form.html.erb`: tags in a collapse behind `shared/list_toggle`, open when Warm-up starts ticked; `is-blank` on the reps wheel before the first set.
  - `app/views/workout_sets/_rest_timer.html.erb`: "Rest" title over the control in every state, a "Start" button, the clock as the Stop button, `data-rest-running` on the box, "goes with set" as a class and a title.
  - `app/views/workout_exercises/show.html.erb`: the rest timer and Add set wrapped in `.add-set`.
  - `app/views/workout_logs/show.html.erb`: the same wrapper in each exercise card's footer.
- **Styles**
  - `app/assets/stylesheets/pages/_workout_log.scss`: wider `.set-fields` gap, `.wheel-select.is-blank`, the `.add-set` container and the rest timer's placement.
- **Locales**
  - `config/locales/home.en.yml`: `shared.list_toggle.labels.tags` "tags".
  - `config/locales/home.pt-BR.yml`: the same, "etiquetas".
  - `config/locales/workout.en.yml`: `workout_sets.rest_timer.start` "Start".
  - `config/locales/workout.pt-BR.yml`: the same, "Iniciar".
- **Tests**
  - `test/integration/set_tags_flow_test.rb`: the tags fold, closed and open with Warm-up.
  - `test/integration/rest_timer_flow_test.rb`: the rest timer beside Add set, with its "Rest" title.
- **Docs**
  - `CLAUDE.md`: the Set tags and Rest timer lines.
  - `doc/Issues/Issues.md`: three potential issues from this branch.
  - `doc/exercise-input-spacing-tags.md`: this doc.

## 9. Known gaps

- Not tried on a real phone. iOS Safari supports container queries from 16; an older iPhone would always show the fallback row.
- Phones under about 384px wide (an iPhone SE or mini at 375) get the old row above the fields, not the new spot.
- A rest running an hour or more shows "1:00:00", which is wider than the spot and would push into the reps box.
- With automatic Warm-up, the first set of each exercise shows the tags open.
- `Features.md` and `Issues.md` had no item for this work (the owner reported it in chat), so nothing moved. Three potential issues were added to `Issues.md` under "Exercise page":
  - "The rest timer beside Reps not seen on a real phone"
  - "A rest of an hour or more is wider than its spot"
  - "Set tags start open with the automatic Warm-up"
