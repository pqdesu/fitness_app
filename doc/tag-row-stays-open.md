# tag-row-stays-open

## 1. Summary

On the exercise page, a set's ⋯ → Tag opens its tag row. Ticking a tag still saves at once, and the page now comes back with that set's tag row open, so a second and third tag are one tap each. Before, the page refresh closed the row after every tick.

- `bin/rails test`: 235 runs, 0 failures. rubocop and brakeman are clean. One integration test was added, and it failed before the fix.
- Checked in Chrome (section 7): two ticks in a row; the Tag button closing the row again; the note; the Edit's Save; the Account preferences; and a 390px frame. The owner tried it on the worktree server before finalizing.

## 2. Timeline

1. The owner gave the go for fix 13 of the audited potential issues, "A second set tag takes another tap".
2. The code was read. The cause is the exercise page's morph refresh (section 3). The plan mirrors fix 7 (`cardio-form-stays-open`): a one-request flash flag that the view reads, and ids on the toggles. The owner approved it.
3. Test first: a new test in `set_tags_flow_test.rb` failed ("found 0" for `#set-<id>-tags.collapse.show`).
4. Built in the controller, the JS controller and the set partial. The test then failed once more, because the Tag button's id did not match the planned `set-<id>-tag-toggle`. The view was changed to the planned id, not the test.
5. Tests, rubocop and brakeman were clean. Checked in Chrome on the 3001 server. The test tags and note on the dev admin's set were taken off afterwards. The owner tried it and asked to finalize and move to the next issue.

## 3. Starting point

- `workout_sets/_set` draws each set. Its ⋯ menu has Tag, a Bootstrap collapse toggle for `#set-<id>-tags`, a row of tag pills (`btn-check` checkboxes). Each pill's `change->row-edit#save` submits the set's hidden form (`edit_set_<id>`) at once, unless the set is being edited.
- `WorkoutSetsController#update` saves and `redirect_back_or_to` the page.
- The exercise page has `turbo_refreshes_with method: :morph, scroll: :preserve`. Coming back to the same address is a morph refresh. Idiomorph puts every attribute back to what the server sent, and the server always sent `class="collapse set-tag-collapse"`, closed. The row shut after each tick.
- The Tag button and "+ Tags" had no id, and always rendered `aria-expanded="false"`.

## 4. Changes

1. **`app/javascript/controllers/row_edit_controller.js`, `save`:**
   ```js
   // A tag's tick (data-row-edit-tags-open-param) sends tags_open, so the page comes back with its tags open.
   save({ params } = {}) {
     if (this.editing) return
     const tagsOpen = this.formTarget.elements.namedItem("tags_open")
     if (tagsOpen) tagsOpen.disabled = !params?.tagsOpen
     this.formTarget.requestSubmit()
   }
   ```
   Only a tag pill carries the Stimulus param, so a note change sends the field disabled, as before. The Account preferences and cardio rows, which use the same controller, have no such field.
2. **`app/views/workout_sets/_set.html.erb`:**
   - The hidden form holds `hidden_field_tag :tags_open, 1, id: nil, disabled: true`. A disabled field is not sent.
   - Each tag pill's data is `{ action: "change->row-edit#save", row_edit_tags_open_param: true }`.
   - `tags_open = flash[:tags_open] == set.id`. The collapse is `class_names("collapse set-tag-collapse", show: tags_open)`.
   - The ⋯ menu's Tag button (`id="set-<id>-tag-toggle"`) and "+ Tags" (`id="set-<id>-tags-add"`) render `aria-expanded="<%= tags_open %>"`.
   - Comments say why.
3. **`app/controllers/workout_sets_controller.rb`, `update`:** `flash[:tags_open] = workout_set.id if params[:tags_open]`, before the redirect, whether or not the save worked.
4. **`test/integration/set_tags_flow_test.rb`:** a new test (section 7).

## 5. Decisions

- **A one-request flash flag, as in fix 7.** The page already passes one-request state through a redirect this way (`flash[:moved] == id` lights a moved row). Rejected:
  - `data-turbo-permanent` on the row: the morph would skip it, but the toggles' `aria-expanded` would still come back "false" while the row shows, and a failed save would leave the ticks out of step with the set.
  - Remembering the open row in JavaScript across the morph: more code, for state the server can draw.
- **Ids on both toggles.** Fix 7 found that a toggle without an id is replaced by the morph, which leaves Bootstrap's Collapse holding a detached button. With the ids, Tag closes the row again after a tick (checked in Chrome).
- **Only a tick from the tag row keeps it open.** The Edit's Save (whose "+ Tags" ticks wait for Save) and a note change come back as before. The JS sends `tags_open` only from a pill, and only when the set is not being edited, because `save` returns early in Edit.
- **A refused tick also keeps the row open**, so it can be ticked again. It shows the "Not updated" alert, as before.
- **No new text, icon or CSS.**

## 6. How it works now

- Exercise page → a set's ⋯ → Tag: the row opens. Tick a tag: it saves, the "Set N updated" notice shows, the chip appears, and the row is still open. Tick another: same again. Tag (or Esc, by leaving the page) closes it.
- Reloading the page, or opening it from elsewhere, shows the row closed (the flag lasts one request).
- In a set's Edit, "+ Tags" ticks wait for Save, and after Save the row is closed, as before.
- To try it: run `bin/rails server -p 3001 -b 127.0.0.1` from the worktree, sign in, open any exercise page with a set, and use a set's ⋯ → Tag.

## 7. Tests and verification

- New `test/integration/set_tags_flow_test.rb`, "a tag ticked from a set's menu comes back with its tags open, for the next tick":
  - a PATCH with `tags_open: 1` saves Warm-up, and the page after the redirect has `#set-<id>-tags.collapse.show`, with both toggles (by their ids) at `aria-expanded=true`;
  - loading the page again shows it closed and `aria-expanded=false`;
  - a PATCH without `tags_open` (the Edit's Save) comes back closed.
  It failed before the fix.
- Full suite: 235 runs, 2997 assertions, 0 failures. `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Chrome, on the worktree server (3001), the dev admin's Seated Lateral Raise (set 4), in one Turbo document (no full page load):
  - ⋯ → Tag opened the row. Ticking Warm-up saved it, and the row stayed open with Tag at `aria-expanded=true`. Ticking Superset saved it with no other tap; both chips showed.
  - Tapping Tag then closed the row (`aria-expanded=false`), so Bootstrap kept hold of the button after the morph.
  - A note change saved ("check") and came back with the note closed, as before.
  - Edit → + Tags → ticking Assisted saved nothing until Save. After Save the chip showed and the row was closed.
  - Account → the automatic-timer preference (row-edit) still saved on tick, and was set back.
  - In a 390px frame, a tick (Drop set) came back with the row open under the chips.
  - Afterwards set 4's tags and note were removed again (shared dev database).
- **Not verified:** on a real phone; a refused tick (it should come back open with the alert); the 320px width.

## 8. Every file changed (6)

App:
- `app/javascript/controllers/row_edit_controller.js`: `save` sends `tags_open` only for a tag's tick.
- `app/views/workout_sets/_set.html.erb`: the hidden `tags_open` field, the pills' param, the row and toggles drawn open from the flash, and ids on the toggles.
- `app/controllers/workout_sets_controller.rb`: `update` sets `flash[:tags_open]` from the param.

Tests:
- `test/integration/set_tags_flow_test.rb`: the new test.

Docs:
- `doc/tag-row-stays-open.md`: this file.
- `doc/Issues/Issues.md`: the issue moved to resolved.

## 9. Known gaps

- It relies on the morph keeping the toggles by their ids, as fix 7 does. A Turbo upgrade that changes how morph matches elements could bring back a stale toggle. This is already noted for Turbo's Back handling under fix 8, so no new potential issue was added.
- Not tried on a real phone.

Issues.md: "A second set tag takes another tap" moved from "Potential issues → Home page" to "Issues resolved → Home page", the area it is listed under. No potential issue was added.
