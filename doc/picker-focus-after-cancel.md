# picker-focus-after-cancel

## 1. Summary

The app's confirm box (`shared/_confirm`, `confirm_dialog.js`) now keeps the keyboard focus when it opens over the "Add exercises" pop-up. After Cancel it gives the focus back to what opened it, and "Add exercises" keeps the focus inside it again.

Before:
- While the box was open, the focus sat behind it in the pop-up, so Escape closed "Add exercises" and left the box open.
- After Cancel, Tab could reach the page behind the pop-up.

A confirm opened from a ⋯ menu item, such as Delete on a workout day, now returns the focus to that ⋯ instead of the top of the page.

Only `app/javascript/confirm_dialog.js` changed.
- `bin/rails test`: 230 runs, 0 failures; rubocop and brakeman clean.
- The test suite does not run JavaScript, so the fix was checked by hand with the keyboard in Chrome.

## 2. Timeline

1. The owner picked this issue as fix 2 of the 16 left by the audit ("Focus after cancelled delete").
2. The cause was traced in Bootstrap 5.3.8's `FocusTrap` (see section 3). The approved plan restarted the pop-up's trap after the box closed and gave the focus back to the opener.
3. The browser check showed the bug was wider than the issue said. While the box was open, the focus was already behind it: pressing Escape closed "Add exercises" and left the confirm box open. The fix was changed to switch the pop-up's trap off *before* the box opens, and on again after.
4. The same check showed that a confirm opened from a ⋯ menu item lost the focus too, because the item is hidden once its menu closes. The ⋯ now takes it.
5. The owner tried it on the worktree server and asked to finalize it.

## 3. Starting point

An admin's × on an exercise in "Add exercises" is a `turbo_method: :delete` link with a `turbo_confirm`. Turbo calls `Turbo.config.forms.confirm`, which `confirm_dialog.js` sets to open `#confirm-modal`, a second Bootstrap modal over the pop-up.

Bootstrap 5.3.8's `FocusTrap` (in the `bootstrap-5.3.8` gem, `assets/javascripts/bootstrap.js`):

```js
activate() {
  if (this._isActive) return
  if (this._config.autofocus) this._config.trapElement.focus()
  EventHandler.off(document, EVENT_KEY)   // ".bs.focustrap": every trap's listeners
  EventHandler.on(document, EVENT_FOCUSIN, ...)
  EventHandler.on(document, EVENT_KEYDOWN_TAB, ...)
  this._isActive = true
}
deactivate() {
  if (!this._isActive) return
  this._isActive = false
  EventHandler.off(document, EVENT_KEY)
}
```

What went wrong, in order:

1. **The box opens.** Its trap focuses the box *before* removing the other listeners. The pop-up's trap is still listening, sees the focus leave the pop-up, and pulls it back to the pop-up's first control (its close button). Then the listeners are swapped. While the box is open, the focus is behind it: Escape reaches the pop-up, and Tab is pulled into the box only on the next move.
2. **The box closes.** Its `deactivate()` removes every listener. The pop-up's trap still has `_isActive = true`, so nothing restarts it, and even `activate()` would return early. Tab can now leave the pop-up.
3. **The box was opened by script**, not by a `data-bs-toggle` button, so Bootstrap gives the focus back to nothing.

## 4. Changes

`app/javascript/confirm_dialog.js`, in `Turbo.config.forms.confirm`.

**Before the box opens:**

```js
const opener = document.activeElement
const below = [...document.querySelectorAll(".modal.show")].find((other) => other !== element)
const belowTrap = below && window.bootstrap.Modal.getInstance(below)?._focustrap
belowTrap?.deactivate()
```

The pop-up's trap stands aside, so the box keeps the focus it takes.

**In the existing `hidden.bs.modal` handler, before `resolve(accepted)`:**

```js
if (below?.classList.contains("show")) belowTrap?.activate()
if (opener?.isConnected) {
  opener.focus()
  if (document.activeElement !== opener) opener.closest(".dropdown")?.querySelector("[data-bs-toggle=dropdown]")?.focus()
}
```

- The pop-up's trap runs again. It is inactive now, so `activate()` does start it.
- The focus goes back to the × that was pressed.
- If the opener cannot take the focus (a ⋯ menu item, hidden once its menu closed), the menu's ⋯ button takes it.

## 5. Decisions

- **Bootstrap's private `Modal#_focustrap` is used.** It is the only way to stop and restart a modal's trap. The alternative, closing and reopening "Add exercises", would lose what was ticked and animate twice. The dependency is named in a code comment and recorded as a potential issue.
- **The focus goes back to the opener for every confirm**, not just over a pop-up. Before, it fell to `<body>` after any cancelled confirm. On accept, the form submits and the page changes anyway, so this does no harm.
- **The ⋯ button takes the focus for a menu item.** That is the nearest control the user can still see and reach.
- **No automated test.** The suite has no system tests and does not run JavaScript. Adding a browser test setup for one script was out of scope.

## 6. How it works now

Keyboard, in "Add exercises" (admin):
1. Tab to an exercise's × and press Enter. The confirm box opens and has the focus.
2. Escape or Cancel closes only the box. "Add exercises" stays open with its ticks, and the focus is on that × again. Tab and Shift+Tab stay inside the pop-up.
3. Delete deletes, as before.

A page confirm (⋯ → Delete on a workout day): after Cancel, the focus is on that ⋯.

Mouse and touch behave as before.

## 7. Tests and verification

- `bin/rails test`: 230 runs, 2950 assertions, 0 failures.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: 0 warnings.

In Chrome (server from the worktree on port 3001, signed in as the development admin, split "PPL/UL", "Add exercises" of Push), with real key presses:
- **Before the second change:** with the box open, the focus was on the pop-up's close button, and Escape closed "Add exercises" and left the box open. This is the behaviour on `master`.
- **After the change:**
  - With the box open, the focus is in it, and Escape closes only the box.
  - The focus is back on "Delete Barbell row", and the ticked exercise is still ticked.
  - 40 Tab and 40 Shift+Tab presses: the focus never stayed outside the pop-up. A `focusin` logger saw Bootstrap's normal wrap-around twice, each pulled straight back.
  - With the mouse (click the ×, click Cancel), then 40 Shift+Tab: the focus stayed inside, on "Delete Upper back row".
- **⋯ → Delete Push, Escape:** the focus is on "Actions for Push", with its focus ring.
- **Delete accepted from the keyboard** (Tab, Tab, Enter) on a throwaway exercise "Zz focus check", created for the check: it was deleted.

One thing seen and left alone: keys pressed in the first moment while the box is still opening (its fade) still reach the pop-up. That is Bootstrap's own behaviour for any modal.

Not verified: with a screen reader; in Safari.

## 8. Every file changed (3)

- `app/javascript/confirm_dialog.js`: the pop-up's trap off while the box is open and on after; the focus back to the opener, or a menu's ⋯.
- `doc/Issues/Issues.md`: the issue moved to "Issues resolved"; one potential issue added.
- `doc/picker-focus-after-cancel.md`: this document.

## 9. Known gaps

- The fix depends on `Modal#_focustrap`, Bootstrap's private field (checked with 5.3.8). Added to "Potential issues" as "The confirm box restarts a pop-up's focus trap through Bootstrap's private field".
- No automated test covers it.

Items moved in `doc/Issues/Issues.md`: "Keyboard focus leaves 'Add exercises' after a cancelled delete" (potential issues, Exercise page) went to "Issues resolved", Exercise page.
