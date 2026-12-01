# calendar-number-centring

## Summary

The day numbers on the calendar (Home and the Month page) sat 1px low in their circles. One CSS line, `line-height: 1` on `.calendar-day`, centres them. Tested: 213 tests and rubocop pass, and the result was measured in Chrome at phone width (390px).

## Timeline

1. **"Investigate the remaining issues, lines 3 to 13 of Issues.md"** (owner, 2026-12-01). The `investigate-issues` skill traced the three open issues: the weekday dropdown on Add workout day, the Month page not going to earlier months, and the off-centre calendar numbers. Nothing was changed. For the numbers, the first reading was `font-variant-numeric: tabular-nums` (unconfirmed then).
2. **The owner described previous months** ("see the logged split and workout in the previous month, do not change it"). A plan was given, and it waits for the owner's go-ahead on its own branch.
3. **"For the off-centre numbers use impeccable and ui/ux pro skill to fix it."** The impeccable skill was used. No "ui/ux pro" skill is installed, and the owner was told.
4. **"Each fix should be its own branch; first fix one, then I will merge, then start the other when I tell you."** This branch has only the number fix. The session's generated branch (`claude/remaining-issues-3-13-b9bebf`) was renamed to `calendar-number-centring`.
5. **"Yes, finalize."** This doc, the Issues.md move, the commit, the push and the pull request.

## Starting point

On the owner's screenshot (`doc/Features/Pics/Screenshot 2026-11-21 080640.png`) the numbers looked slightly off centre. The calendar draws each day as a `display: grid; place-items: center` circle, 44px wide (`app/assets/stylesheets/pages/_dashboard_calendar.scss`). The number is 14px (`$fs-small`) and inherits the body's line height of 1.5, a 21px line.

## Investigation

- **The digit style was ruled out.** A test page drew Inter numbers (1, 11, 16, 21, 7, 28) in circles at 10× size, with `tabular-nums` and with `proportional-nums`, over a red crosshair. Both styles sat on the centre, so `tabular-nums` was not the cause and stays.
- **The screenshot was measured pixel by pixel.** A short Ruby PNG reader (scratch only, not committed) measured the digits' ink against the rings. Inside the "16" and "18" rings, the digits' ink centre was 1px below the ring's centre and half a pixel to the right. In the plain rows, the columns lined up to within half a pixel.
- **The cause is the line box.** A 21px line in a 44px circle starts 11.5px down. Inside it the text's content box starts 13.5px down, and Chrome puts the text on whole pixels, so the half pixel rounded down and the number landed 1px low. The current page had the same 13.5px offset, measured in the live app.

## Changes

`app/assets/stylesheets/pages/_dashboard_calendar.scss`, in `.calendar-day`:

```scss
  font-size: $fs-small;
  font-weight: 500;
  // The text line as tall as the font: an inherited 1.5 leaves a half pixel above it, and the number sat 1px low
  line-height: 1;
```

Measured in the real Month page at 390px, before and after, by toggling the rule:

| | text box top | digits' centre (circle centre 22px) |
|---|---|---|
| before (`line-height: 1.5`) | 13.5px | 22.4px, then rounded 1px low |
| after (`line-height: 1`) | 13px | 21.9px |

## Decisions

- **Kept `tabular-nums`.** It was the first guess, but the 10× test showed it centres correctly in Inter. Changing it would not have fixed anything.
- **Fixed the line height rather than nudging the text** (no `padding-top` or `transform`). A nudge would depend on the font and size. `line-height: 1` removes the half pixel where it comes from.
- **Only the calendar's circles.** The week strip (`splits/_week`) was not reported and was not changed.

## How it works now

Every calendar day (`.calendar-day`: plain, planned, missed, extra, today, and the days of the months around it) draws its number on a 14px line, centred by the circle's grid. The Home calendar and the Month page share the rule. Try it with `bin/rails server`: open Home, unfold the calendar, or open Month.

## Tests and verification

- `bin/rails test`: 213 runs, 2695 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses.
- Chrome: the Month page served from this worktree on port 3001, signed in with the development seed admin, loaded in a 390px frame. The circles are 44px, and the before and after values are in the table above. The zoomed render looked centred.
- **Not verified:** Safari on a real iPhone, which may round differently. This is added to Issues.md under Potential issues.

## Every file changed (3)

- `app/assets/stylesheets/pages/_dashboard_calendar.scss`: `line-height: 1` on `.calendar-day`, with a one-line reason.
- `doc/Issues/Issues.md`: "Calendar and week" (off-centre numbers) moved to Issues resolved, under Home page, with its cause and fix. Added the potential issue "Calendar numbers not checked on an iPhone" under Home page.
- `doc/calendar-number-centring.md`: this doc.

## Known gaps

- Not checked on iPhone Safari (see above).
- The other two open issues (the weekday dropdown on Add workout day, previous months on the Month page) are untouched. Each will get its own branch when the owner says.
