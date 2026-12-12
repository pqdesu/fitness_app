# moved-row-highlight

## 1. Summary

A row moved up or down (by drag or by its Move up / Move down buttons) lights up for a moment (`.just-moved`), so the eye follows it. Moving the same row again used to show nothing the second time. Now it lights up on every move. The change is a few lines of JavaScript in `app/javascript/row_moves.js`.

- `bin/rails test`: 234 runs, 0 failures. rubocop and brakeman are clean. No test was added: the change is JS only, which the Minitest suite does not run (CLAUDE.md), so it was checked in Chrome (section 7).
- The owner tried it on the worktree server before finalizing.

## 2. Timeline

1. The owner gave the go for fix 14 of the audited potential issues, "The moved-row highlight does not flash twice".
2. The code was read (section 3). In plan mode the approach was set: restart the animation after the morph, in `row_moves.js`. The owner approved the plan.
3. The bug was reproduced in Chrome before the change (section 7). Along the way two things in the test setup were found: a folded day card runs no animation, and a Chrome window behind other windows draws no frames. Neither is about the app.
4. Built, checked on the split page and a workout day's "In this workout", and the test moves' order was put back. Tests, rubocop and brakeman were clean.
5. The owner tried it and asked to finalize and move to the next issue.

## 3. Starting point

- Three pages draw the moved row with `.just-moved`, read from a one-request flash (`flash[:moved] == id`):
  - `splits/show`;
  - `workout_days/show`;
  - `workout_logs/show`.
  The flash is set by `WorkoutExercisesController#move` and `WorkoutLogExercisesController` (move and the "add where dropped").
- `app/assets/stylesheets/components/_lists.scss`:
  ```scss
  .just-moved { animation: just-moved 1.2s ease-out; }
  @keyframes just-moved { from { background-color: $primary-soft; } }
  ```
- Each move returns to the same address and Turbo refreshes it by morph (`turbo_refreshes_with method: :morph`). A morph changes only what differs. On a second move of the same row, the row already has `class="just-moved"`, the new page has the same, and nothing changes. A CSS animation starts only when it is first applied, so it did not run again.

## 4. Changes

`app/javascript/row_moves.js`, after its existing `turbo:morph` listener (which puts the focus back after a keyboard move):

```js
// A row moved again keeps .just-moved through the morph, so its highlight would not run again: taking
// the class off and putting it back after a reflow starts the animation over.
document.addEventListener("turbo:morph", () => {
  document.querySelectorAll(".just-moved").forEach((row) => {
    row.classList.remove("just-moved")
    void row.offsetWidth
    row.classList.add("just-moved")
  })
})
```

`void row.offsetWidth` forces a layout between the two class changes, so the browser sees the animation removed and then applied again, and starts it from 0.

## 5. Decisions

- **Restart in JS after the morph.** Only the browser can restart a CSS animation already in place. Rejected:
  - A changing attribute or a per-request value on the row: the morph would update it, but that does not restart an animation.
  - Two identical keyframes used in turn: the server would have to know a move is a repeat, which needs more state.
- **In `row_moves.js`.** It is the file that already acts when the page comes back after a move, and it already listens for `turbo:morph`. No new file, import or importmap entry.
- **Every `.just-moved` row, on every morph.** Only the moved row ever has the class (one-request flash). A row that has just got it is restarted a few ms in, which cannot be seen. A move that ends in a full page load (not a morph) starts the animation by itself.
- **No server, view or CSS change, no new text or icon.**

## 6. How it works now

- Split page (a day unfolded), a workout day's "In this workout", or a logged workout's exercises: move a row up or down, by drag or with Move up / Move down (Tab reaches them). It lights up. Move it again: it lights up again.
- Reduced motion is as before: the same `.just-moved` animation runs (it is a background fade, not movement).

## 7. Tests and verification

- No Minitest test (JS only). The existing tests that check `.just-moved` on the moved row still pass.
- Full suite: 234 runs, 2990 assertions, 0 failures. `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Chrome, on the worktree server (3001), as the dev admin:
  - **Before the change, split 1, Push unfolded, frames running** (`animationstart` listened for): the first Move up of row 5 started the highlight. The second Move up and the following Move down started nothing.
  - **After the change, split 1, Push:** right after each morph, `getAnimations()` on the row read `just-moved: running @ 0 ms`:
    - for row 6's Move up, Move up, Move down;
    - for row 3's first move.
  - **After the change, Lower, Wed 18 Nov (`/workout_days/11?date=2026-11-18`), "In this workout":** row 12's Move up, Move up, Move down all read `running @ 0 ms`.
  - The keyboard move still put the focus back on the row's button.
  - The test moves had numbered Push's planned exercises and the 18 Nov workout's exercises. Their `position` was set back to NULL afterwards (shared dev database).
- Test setup notes: a row in a folded day card runs no animation (it is hidden), and a Chrome window that is not drawn runs no frames, so `animationstart` does not fire. The checks above were made with the card open, reading `getAnimations()`.
- **Not verified:** a drag (it comes back through the same morph and the same listener, but only the buttons were used); a logged workout's page (same class and morph); on a real phone.

## 8. Every file changed (3)

App:
- `app/javascript/row_moves.js`: restarts the `.just-moved` highlight after each morph.

Docs:
- `doc/moved-row-highlight.md`: this file.
- `doc/Issues/Issues.md`: the issue moved to resolved.

## 9. Known gaps

- It depends on Turbo firing `turbo:morph` after a morph refresh, as the focus restore in the same file already does. A Turbo upgrade that renames or drops that event would bring the bug back. It is covered by the existing fix 8 note on checking after a Turbo upgrade, so no new potential issue was added.
- A drag and the logged workout's page were not checked by hand.

Issues.md: "The moved-row highlight does not flash twice" moved from "Potential issues → Home page" to "Issues resolved → Home page", the area it is listed under. No potential issue was added.
