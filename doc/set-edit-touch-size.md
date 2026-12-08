# set-edit-touch-size

## 1. Summary

On a touch screen, the reps wheel is now 44px wide and a set's Edit Cancel and Save are 46px tall. Both meet the app's 44px touch size. The wheel appears in a set's Edit and in Add set. A desktop (mouse) keeps them as they were: wheel 38px, buttons 38px tall, the "thinner" look the owner chose on 2026-12-02. On phones under 360px wide, the reps column is 4px wider so the wheel fits. The gap beside the weight's title closes up so "Weight" stays inside the card.

- `bin/rails test`: 234 runs, 0 failures. rubocop and brakeman are clean. No test was added or changed, because the change is CSS only and the integration tests do not see styles.
- Checked in Chrome at 390px and 320px, with touch-screen styles emulated (see section 7). The owner tried it on the worktree server before finalizing.

## 2. Timeline

1. The owner picked this as fix 4 of the 16 issues left by the audit ("reps wheel and Edit buttons 38px").
2. The edit row was measured in Chrome on the test user's Incline Press (Mon 7 Dec) at 390px and 320px.
3. In plan mode the owner was asked whether to change both the wheel and Cancel/Save, or only the wheel (they had asked for thinner buttons on 2026-12-02), or neither. They chose **wheel and buttons, on touch screens**. The plan was approved.
4. Built. The 320px check showed that the wider reps column pushed "Weight" 4px past the card's edge, so the narrow-phone rule was adjusted (section 4, change 3).
5. The owner tried it and asked to finalize, and to start the next issue only when they say so.

## 3. Starting point

`app/assets/stylesheets/pages/_workout_log.scss`:

```scss
.form-select.wheel-select { width: 2.375rem; padding-left: 0; padding-right: 0; ... }   // 38px wide
.set-edit-actions .btn { --bs-btn-padding-y: .375rem; }                                 // about 38px tall
...
@media (max-width: 359.98px) {
  .set-table {
    th.set-reps { width: 2.75rem; }                                                     // 44px column
    .set-reps { padding-left: .25rem; }
  }
}
```

`_layout.scss` already gives every `.btn` `--bs-btn-padding-y: .625rem` and every `.form-select` `min-height: 2.75rem` under `@media (pointer: coarse)`. So on a phone the wheel was already 44px tall, but only 38px wide. The `.set-edit-actions .btn` rule (same specificity, later in the file) brought Cancel/Save back down to 38px.

Measured before the change:

| | 390px | 320px |
|---|---|---|
| Reps column | 52px | 44px (36px content, the wheel already overflowed it by 2px) |
| Wheel | 38 × 38 | 38 × 38 |
| Cancel / Save | 161 × 38 | 130 × 38 |
| Weight box | 105px | 75px |

## 4. Changes

All in `app/assets/stylesheets/pages/_workout_log.scss`.

1. **A touch-screen block after the edit-action rules.**
   ```scss
   // On a touch screen the reps wheel and Cancel/Save keep the 44px touch size (owner, 2026-12-09).
   @media (pointer: coarse) {
     .form-select.wheel-select { width: 2.75rem; }
     .set-edit-actions .btn { --bs-btn-padding-y: .625rem; }
   }
   ```
   The padding is the same `.625rem` that `_layout.scss` gives every button on a touch screen, so Cancel/Save are as tall as Add set and the other buttons. `.form-select.wheel-select.is-blank` (the wheel reading "reps" before the first set) has one more class, so its `width: auto` still wins.
2. **Comment above the edit row:** "Cancel and Save, thinner, cover the whole row" now reads "thinner on a desktop".
3. **The narrow-phone block (under 360px):**
   ```scss
   // room for the 44px wheel beside its .25rem; the weight's title closes up so it stays inside the card
   th.set-reps { width: 3rem; }                    // was 2.75rem
   .set-edit-weight .weight-title { gap: .25rem; } // was .5rem (from .weight-title)
   ```
   The column is 48px: the 44px wheel plus the reps' .25rem padding. The 4px come from the weight column. "Weight", its BW switch and "BW" form a row about 112px wide, right-aligned in the weight column, so they moved 4px left. The first try (a 52px column) put "Weight" at 8px, past the card's border at 12px. With the 48px column and the title gap 4px smaller, "Weight" starts at 16px, exactly where it was before.

## 5. Decisions

- **Touch screens only.** The issue is a touch size. With a mouse the 38px look stays, which keeps the owner's "thinner" Cancel/Save of 2026-12-02 on a desktop. The owner chose this ("Wheel and buttons") over "Wheel only" and "Leave both".
- **`pointer: coarse`, not a width.** `_layout.scss` already sizes touch targets this way, so the wheel and the buttons follow the same switch as every other control.
- **Narrow phones: 3rem column plus a smaller title gap.** Rejected:
  - A 3.25rem column alone pushes "Weight" past the card.
  - A narrower Rest column (3.25rem) leaves the rest box (58px) overflowing its column into the ⋯ column.
  - The first column has no spare room (set badge 26px + padding 8px in 36px).
- **The cramped BW weight under 360px is not fixed here** (one fix per branch). See section 9.

## 6. How it works now

- On a phone, tap a set's weight or reps (or ⋯ → Edit): the reps wheel is a 44 × 44 box, and Cancel and Save below are 46px tall. Add set's wheel is 44 × 44 too.
- On a desktop with a mouse, everything looks as before.
- Under 360px wide, the reps column is 48px and the weight column 4px narrower. "Weight", the switch and "BW" sit 4px closer together.
- To try it: `bin/rails server`, sign in, open an exercise with sets on a phone (or Chrome DevTools device mode, which reports `pointer: coarse`).

## 7. Tests and verification

- `bin/rails test`: 234 runs, 2990 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Chrome, worktree server on port 3001, test user, Incline Press on Mon 7 Dec, in iframes 390px and 320px wide. Chrome here has a mouse (`pointer: fine`), so the touch screen was emulated: the compiled `(pointer: coarse)` rules were read from the page's own stylesheets and applied through an adopted stylesheet. That also confirmed the new rules are in the compiled CSS.

  | | 390px mouse | 390px touch | 320px mouse | 320px touch |
  |---|---|---|---|---|
  | Wheel | 38 × 38 | 44 × 44 | 38 × 38 | 44 × 44 |
  | Wheel inside its column | yes | yes | yes | yes |
  | Cancel / Save height | 38 | 46 | 38 | 46 |
  | "Weight" title left edge (card at 12) | 54 | 54 | 16 | 16 |
  | Page overflows sideways | no | no | no | no |

- Add set's wheel: 44 × 44 at both widths (touch), and its row does not overflow.
- BW switched on: tried at both widths. 390px is fine. At 320px the number is cramped (section 9).
- Not verified: a real phone. Nothing in this branch was seen on a physical device by me; the owner tried the worktree server.

## 8. Every file changed

- `app/assets/stylesheets/pages/_workout_log.scss`: the touch-screen block for the wheel and Cancel/Save, the narrow-phone reps column and title gap, and an updated comment.
- `doc/Issues/Issues.md`: moved "The reps wheel and the edit buttons under the 44px touch size" to "Issues resolved" (Exercise page) with how it was fixed. Added the potential issue "The weight in a set's Edit is too narrow below 360px with BW on" under a new "Exercise page" heading in "Potential issues".
- `doc/set-edit-touch-size.md`: this document.

3 files.

## 9. Known gaps

- **BW weight under 360px.** On a phone under 360px wide, a set's Edit with BW on leaves the weight number about 7px of room, so "16" does not show while editing. It was already too narrow on `master` (about 11px); this branch took 4px more. Phones 360px and wider are not affected. It is recorded under "Potential issues".
- Touch sizes were checked by emulation in Chrome, not on a real phone.
