# cardio-form-stays-open

## 1. Summary

On today's workout, a cardio exercise's Add form sits folded behind "Add manually". When an add is refused (most often no time typed), the page now comes back with the form **open** under the "Not added: …" message, and "Add manually" says it is open. Opening the page again later starts folded, as before. "Add manually" also got an id, so its open/closed state keeps following the form after the page's refresh. Before, it stopped doing that, on `master` too.

- `bin/rails test`: 235 runs, 3002 assertions, 0 failures (1 new test). Rubocop and brakeman are clean.
- Checked in Chrome at 390px as the dev admin. The owner then tried it on the worktree server.

## 2. Timeline

1. The owner finalized fix 6 (`empty-workout-move`, PR #61) and asked to move on, to fix 7 of the 16: "A failed manual cardio add folds the form again".
2. Plan mode: a one-request flash flag through the redirect, read by the form and its toggle, plus a regression test. The owner approved it.
3. The test was written first and failed on the folded form. Then the change. Tests, rubocop (one long line, wrapped) and brakeman followed.
4. Chrome showed a second problem: after the refused add, tapping "Add manually" folded and opened the form, but the button's `aria-expanded` no longer changed. The cause was found (section 3), and an id on the button fixed it. One assertion was added to the new test.
5. The owner tried it on port 3001 and asked to finalize it and move on.

## 3. Starting point

`app/views/cardio_entries/_form.html.erb`:

```erb
<% folded = (local_assigns[:date] || entry&.workout_log&.date) == Date.current && !entry&.rest_started_at %>
<div class="<%= class_names("collapse", show: !folded) %>" id="cardio-form-…">
```

`CardioEntriesController#create` redirects back on every outcome. A refused row (no time, or the workout could not be started) returned to the page, which drew the form folded again. The user then had to tap "Add manually" once more to correct it.

`app/views/cardio_entries/_timer.html.erb` drew "Add manually" with `aria-expanded="false"` always, and with no id.

**The second problem.** The exercise page refreshes by morphing (`turbo_refreshes_with method: :morph`). The morph keeps the form's collapse element (it has an id), and with it the Bootstrap `Collapse` instance made by the first tap. But it replaced the "Add manually" button, which had no id. The instance's trigger list still pointed at the old, detached button, so later taps opened and folded the form while the visible button kept a stale `aria-expanded`. Checked in Chrome: `Collapse.getInstance(form)._triggerArray[0]` was not the button on the page and was no longer connected. This happened on `master` too, after any refresh that followed a tap on "Add manually".

## 4. Changes

### `app/controllers/cardio_entries_controller.rb`

Both refusals of `create`, the row not saved and the workout not startable (`rescue ActiveRecord::RecordInvalid`), add a one-request flag next to the alert:

```ruby
# cardio_open: the form comes back open to correct it (cardio_entries/_form).
redirect_to back, alert: t("flash.cardio_entries.create.not_added", error: errors_of(cardio_entry)),
                  flash: { cardio_open: true }
```

### `app/views/cardio_entries/_form.html.erb`

```erb
<%# A refused add comes back open, to be corrected (CardioEntriesController#create). %>
<% folded = … && !entry&.rest_started_at && !flash[:cardio_open] %>
```

### `app/views/cardio_entries/_timer.html.erb`

"Add manually" starts with the state the form has, and has an id:

```erb
<%# The id keeps this button through the page's morph refresh, so Bootstrap's collapse (kept too) still updates it. %>
<button type="button" id="<%= form_id %>-toggle" class="btn btn-light" data-bs-toggle="collapse"
        data-bs-target="#<%= form_id %>" aria-expanded="<%= flash[:cardio_open].present? %>" aria-controls="<%= form_id %>">
```

### `test/integration/cardio_flow_test.rb`

New test, "a refused add on today's workout comes back with the form open". A planned treadmill on today's workout gets a row with incline and speed but no time. After the redirect:
- the "Not added" message shows;
- the form is `.collapse.show`, and "Add manually" has `aria-expanded=true` and its id;
- loading the page again shows it folded with `aria-expanded=false`.

It failed before the change. The existing tests are unchanged, including the one that checks the form starts folded behind "Add manually".

## 5. Decisions

- **A flash flag, not a redirect parameter or a render.** `flash[:moved]` already carries a one-request state through a redirect (the moved row lit up), so this mirrors it. Rendering the page on failure would also keep the typed values, but `show` needs many instance variables from two controllers. That is much more code for the part the issue names, so it was left out.
- **Both refusals set the flag.** The second one ("this split already has another workout that day") is also corrected in the form. On a day not today the form is never folded, so the flag changes nothing there.
- **An id rather than JavaScript for the stale toggle.** The alternative was disposing the Collapse instance on Turbo's morph events. An id lets the morph keep the same button, so Bootstrap's own code goes on working. It is one attribute.
- **The id fix is in this branch** although the stale state existed on `master`: without it, the open state this fix sets would stop being right after the first tap.

## 6. How it works now

On today's workout, on a cardio exercise with no timer running or stopped:
- **Opening the page:** the form is folded behind "Start cardio timer" / "Add manually", as before.
- **A refused add:** the page comes back with "Not added: …", the form open, and "Add manually" saying it is open. Tapping it folds the form, and tapping again opens it, with its state following each time.
- **A good add:** the row is saved, and the refresh folds the form again, as before.
- **The typed incline and speed** are not kept after a refusal. The form pre-fills from the last row, as before.

## 7. Tests and verification

- `bin/rails test`: 235 runs, 3002 assertions, 0 failures.
- `bundle exec rubocop`: no offenses (one line was wrapped).
- `bundle exec brakeman`: 0 warnings.

In Chrome, with the server from the worktree on port 3001, signed in as the dev admin, in a 390px frame sized from script. Treadmill was added to today's Lower through "Add exercises":
1. A fresh page showed the form folded and the toggle with `aria-expanded=false`. "Add manually" opened it.
2. Incline 4, speed 6.5, Min and Sec empty, then Add: "Not added: Time is not a number." The form was open and the toggle `true`.
3. Without the id, tapping the toggle then folded the form but left it `true`. With the id: `false`, then `true` on the next tap.
4. 12 min, then Add: "Treadmill added.", the form folded. A reload left it folded and `false`.
5. Again with the id: a refused add, then two taps (each state correct), then a good add of 5 min, then a tap (opened, `true`).

The Chrome check left data in the shared development database: Treadmill with two rows (12 min and 5 min) in the dev admin's Lower of Wed 9 Dec 2026.

Not verified: a real phone or a screen reader.

## 8. Every file changed (6)

- `app/controllers/cardio_entries_controller.rb`: the two refusals of `create` pass `flash[:cardio_open]`.
- `app/views/cardio_entries/_form.html.erb`: the form is open when the flag is set.
- `app/views/cardio_entries/_timer.html.erb`: "Add manually" has an id, and `aria-expanded` follows the flag.
- `test/integration/cardio_flow_test.rb`: one test.
- `doc/Issues/Issues.md`: the issue moved to "Issues resolved".
- `doc/cardio-form-stays-open.md`: this document.

## 9. Known gaps

- The typed incline and speed are not kept after a refused add (section 5). This is not a new risk, so it was not recorded as a potential issue.

Items moved in `doc/Issues/Issues.md`: "A failed manual add folds the cardio form again" moved from Potential issues (Exercise page) to "Issues resolved" (Exercise page). No potential issue was added.
