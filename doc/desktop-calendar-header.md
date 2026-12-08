# desktop-calendar-header

## 1. Summary

On Home, from desktop width, the calendar's month name is now a plain heading instead of a fold button that folded nothing. A screen reader no longer hears "collapsed" for a calendar that is on screen, and Tab no longer stops on it. On a phone nothing changed: the month name still folds and unfolds the calendar.

- `bin/rails test`: 231 runs, 0 failures (1 new test); rubocop and brakeman clean.
- Checked in Chrome at 1280 px and 390 px.

## 2. Timeline

1. The owner picked this as fix 3 of the 16 issues left by the audit ("Desktop calendar 'collapsed'").
2. Plan mode: two headings, one per width, with markup and CSS only. The owner approved it.
3. Built, tested and checked in Chrome. The owner tried it on the worktree server and asked to finalize it, and to start the next issue only when they say so.

## 3. Starting point

`app/views/pages/_calendar.html.erb`, on Home (`foldable`, the default):

```erb
<h2><button type="button" class="calendar-toggle collapsed" data-bs-toggle="collapse" data-bs-target="#calendar-body"
            aria-expanded="false" aria-controls="calendar-body">November 2026<i class="fa-solid fa-chevron-down"></i></button></h2>
```

The body (`#calendar-body`) is a Bootstrap `.collapse`, folded at first. From desktop width (`lg`, 992 px) `_dashboard_calendar.scss` showed it anyway and hid the chevron:

```scss
@include media-breakpoint-up(lg) {
  .calendar-card #calendar-body.collapse:not(.show) { display: block; }
  .calendar-toggle { cursor: default; .fa-chevron-down { display: none; } }
}
```

So on desktop the month name was still a button with `aria-expanded="false"`:
- a screen reader announced a folded calendar that was open;
- Tab stopped on it;
- a click toggled the `.show` class with no visible effect.

The Month page (`foldable: false`) already had a plain `<h2>`.

## 4. Changes

### `app/views/pages/_calendar.html.erb`

When foldable, the header renders both headings, with a comment saying why:

```erb
<h2 class="d-lg-none"><button type="button" class="calendar-toggle collapsed" … aria-expanded="false" …>…</button></h2>
<h2 class="d-none d-lg-block"><%= l(month, format: :month_year).upcase_first %></h2>
```

- `d-lg-none`: the fold button, below desktop width only.
- `d-none d-lg-block`: the plain heading, from desktop width only.

`display: none` takes the hidden one out of the page for screen readers and for Tab, so each width has one heading. The body and the "Month" link are unchanged.

### `app/assets/stylesheets/pages/_dashboard_calendar.scss`

The desktop rule `.calendar-toggle { cursor: default; .fa-chevron-down { display: none; } }` is deleted: the button is no longer shown there. The rule that keeps the body open from desktop width stays, and its comment now says the heading is a plain one there.

### `test/integration/dashboard_flow_test.rb`

New test, "from desktop width the calendar's name is a plain heading; only the phone's is a fold button":
- the phone's `h2.d-lg-none` holds the fold button (`data-bs-target='#calendar-body'`, `aria-expanded=false`) with the month name;
- the desktop `h2.d-none.d-lg-block` has the month name and no button;
- the card has exactly two `h2`;
- the Month page still has one plain `h2` and no `.calendar-toggle`.

The existing test of the fold button (`.calendar-card h2 button.calendar-toggle…`) passes unchanged.

## 5. Decisions

- **Two headings chosen by CSS width, no script.** The alternative was a script that rewrites `aria-expanded` or disables the button by width. That means more code for the same result, and it needs to react to resizes. Bootstrap's display classes already switch at the same `lg` breakpoint the calendar's own rule uses.
- **The month name is written twice in the HTML.** Only one is ever displayed or reachable, so a reader never hears it twice.
- **The chevron rule was deleted, not kept "just in case".** Nothing shows the button from desktop width any more.

## 6. How it works now

- **Phone and tablet (under 992 px):** "December 2026 ⌄" folds and unfolds the calendar, which starts folded, as before.
- **Desktop (992 px and up):** the calendar sits open in its column under a plain "December 2026" heading, with "Month" on the right. Tab moves from the page's previous control to "Month".
- **The Month page:** unchanged.

## 7. Tests and verification

- `bin/rails test`: 231 runs, 2958 assertions, 0 failures.
- `bundle exec rubocop`: no offenses.
- `bundle exec brakeman`: 0 warnings.

In Chrome, with the server from the worktree on port 3001, signed in as the seeded test user. Home was loaded in two frames on one page, 1280 px and 390 px wide. The frames were sized from script because the content security policy blocks inline `style=`.
- **1280 px:** the plain heading is shown and the fold button hidden. The body is open (`display: block`). The only reachable control in the calendar's header is "Month". The heading looks as before.
- **390 px:** the fold button is shown and the plain heading hidden. Tapping the month name opened the calendar (`aria-expanded="true"`) and turned the chevron.

Not verified: with a screen reader; between 992 and 1280 px (the same `lg` rule applies).

## 8. Every file changed (5)

- `app/views/pages/_calendar.html.erb`: the fold button below desktop width, a plain heading from desktop width.
- `app/assets/stylesheets/pages/_dashboard_calendar.scss`: the desktop chevron rule deleted.
- `test/integration/dashboard_flow_test.rb`: one test.
- `doc/Issues/Issues.md`: the issue moved to "Issues resolved".
- `doc/desktop-calendar-header.md`: this document.

## 9. Known gaps

None from this change. No potential issue was added.

Items moved in `doc/Issues/Issues.md`: "The desktop calendar keeps a fold button that does nothing" (potential issues, Home page) went to "Issues resolved", Home page.
