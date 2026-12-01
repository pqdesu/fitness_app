# previous-months

## Summary

The Month page (`/dashboard/month`) can now show earlier months. Arrows beside the month's name go to the month before and the month after, and there is no "after" arrow on the current month. A month is picked with `?date=YYYY-MM-DD` (any day of it). A later month, or a date that cannot be read, shows the current month.

State: tested. The full suite passes (214 runs, 2724 assertions, 0 failures). Rubocop and brakeman report nothing. The page was checked in Chrome at 390 px wide with a mouse, not on a phone.

## Timeline

1. The owner asked to "fix the newx month issue". That is the open issue in `doc/Issues/Issues.md` under "Month": "be able to check previous months as well".
2. Traced the cause in `PagesController#month`, `Dashboard` and `pages/_calendar`.
3. Added the month choice, the arrows and an integration test. Ran the suite, rubocop and brakeman.
4. Checked the page in Chrome at 390 px from a server run in the worktree on port 3001, signed in as the seeded admin. Made the arrows `btn-sm` so they reach 44 px on a touch screen.
5. Moved the issue to "Issues resolved" and added a potential issue.
6. The owner looked at the page, then asked to finalize.

The branch was created by the app as `claude/newx-month-issue-40e427` and renamed to `previous-months` before anything was pushed, following the branch-name rule.

## Starting point

- `PagesController#month` always did `Dashboard.new(current_user, Date.current)`.
- `Dashboard` used `today` for two things: today's date (the today ring, planned vs missed days, this week) and the month to cover (`calendar_weeks`, `month_logs`).
- `pages/_calendar` used `today` for the heading, the `aria-label` and which days are "outside" the month.
- So the Month page could only ever show the current month, and there was no control to choose another.

## Changes

### `Dashboard` takes a month apart from today

Before:

```ruby
attr_reader :user, :today

def initialize(user, today)
```

After:

```ruby
attr_reader :user, :today, :month

def initialize(user, today, month: today)
  ...
  @month = month
end
```

`calendar_weeks` and `month_logs` now use `month` instead of `today`. Everything else (today's workout, this week, the week strip, `DayStates`) still uses `today`. Home calls `Dashboard.new(user, today)` unchanged, so for Home `month` is today and nothing changes.

`several_splits?` became a one-line method (`def several_splits? = user.splits.count > 1`, the form this file already uses for `day_states` and `calendar_states`), because the class was one line over rubocop's `Metrics/ClassLength` limit of 100. It behaves the same.

### `PagesController#month` reads `?date=`

```ruby
def month
  today = Date.current
  @dashboard = Dashboard.new(current_user, today, month: [requested_date || today, today].min.beginning_of_month)
end

private

def requested_date
  date = text_param(:date)
  Date.iso8601(date) if date.present?
rescue Date::Error
  nil
end
```

- `text_param` (in `ApplicationController`) accepts only a string, so `?date[]=` cannot break it.
- `Date.iso8601` with `rescue Date::Error` follows how `LoggingDate#logging_date` reads `?date=`.
- `[…, today].min` keeps it from going past the current month.

### `pages/month.html.erb`: the heading and the arrows

- The `h1` shows `dashboard.month` instead of `dashboard.today`.
- A `nav.header-actions` (labelled "Months" / "Meses") holds:
  - ‹: always shown, linking to `dashboard_month_path(date: <first of the previous month>)`, with `rel="prev"`.
  - ›: only while the next month is not after today, with `rel="next"`.
- Each arrow is an icon (`fa-chevron-left` / `fa-chevron-right`, already in `$fa-used-icons`). Its `aria-label` and `title` are the month it leads to ("October 2026"), localized through `l(…, format: :month_year)`.
- The arrows are `btn btn-light btn-sm`, like the pagination arrows. The `(pointer: coarse)` rule in `components/_layout.scss` makes a `btn-sm` at least 44 px on a touch screen.
- The calendar gets `month: dashboard.month`.

### `pages/_calendar.html.erb`: a `month` value

`month = local_assigns.fetch(:month, today)`. The heading, the `aria-label`, `is-outside` and "which days show their state" now use `month`. The today ring (`is-today`, `aria-current`) and the current week's row still use `today`. On an earlier month, today and this week's row are not in the grid, so they do not show.

### Locales

`pages.month.months`: "Months" in `home.en.yml`, "Meses" in `home.pt-BR.yml` (the `nav`'s label).

### Test

`test/integration/dashboard_flow_test.rb`, "the Month page goes back to earlier months, never past this one". Set on 18 November 2026, it checks:

- November has ‹ to October, labelled "October 2026", and no ›.
- October shows October's exercise and not November's.
- October's calendar is labelled "October 2026", its logged day is a link and not "outside", and no day is today.
- October has ‹ to September and › to November.
- September with nothing logged shows the empty state.
- `?date=2027-01-01` and `?date=nope` show November with no ›.

## Decisions

- **`?date=` rather than `?month=`.** `back_trail.js#samePage` treats addresses that differ only by `from=` or `date=` as the same page. So paging through months never adds Back steps, and Back still leads Home. With `?month=`, every month visited would have been a step to go back through. This was checked in the browser: after going November → October, the trail held one `/dashboard/month` entry.
- **No future months.** The issue asks for previous months, and a future month has nothing logged. A later date shows the current month rather than an error.
- **An unreadable date shows the current month** rather than an error page, matching `LoggingDate`.
- **No earliest limit.** ‹ keeps going before the first workout and shows "No workouts logged this month." Stopping at the first logged month would need another query and was not asked for.
- **Icon-only arrows labelled with the target month**, so no new visible text was needed (the only new key is the `nav`'s label). Chevrons beside a month heading are a common pattern.
- **`btn-sm`** so the existing touch rule gives the 44 px target, as on the pagination arrows. A plain `.btn` icon button measured 38 × 38 px.
- **Home unchanged.** The calendar's `month` defaults to `today`, and Home's "Month" link still opens the current month.
- **Missed days in an earlier month** still follow today's plan (`DayStates` with the active split). That was already a known risk; it was left as it is.

## How it works now

- Home → calendar → "Month" opens `/dashboard/month`, the current month.
- ‹ opens `/dashboard/month?date=2026-10-01` (October), and so on backwards. › comes back, up to the current month.
- Each month shows its calendar, totals, splits and exercises. Logged days link to their workouts as before. Missed days follow the active split's plan, and links still open that workout on that date to log it late.
- Back (the round arrow) returns Home from any month.

To try it: `bin/rails server`, sign in, open Home → Month and tap ‹.

## Tests and verification

- `bin/rails test`: 214 runs, 2724 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses (after the `several_splits?` change).
- `bundle exec brakeman`: no warnings.
- Browser: Chrome (WSL) from a worktree server on port 3001, signed in as the seeded admin. The page was shown in a 390 px wide frame, because the window would not resize.
  - November: heading, two arrows and the calendar, no sideways scroll (scroll width 375 in 390).
  - October: empty state, no today ring.
  - Back trail: one `/dashboard/month` entry.
  - Arrows: 25 × 31 px with a mouse (Bootstrap's compact size). The touch size was not seen.
- Not verified: a real phone or touch emulation (the arrows' 44 px), Portuguese on this page in the browser (the keys are covered by `locale_keys_test.rb`), and a month with real data before November (the dev data starts on 16 November).

## Feature and issue lists

- `doc/Issues/Issues.md`: "Month" ("be able to check previous months as well") moved from the open issues to "Issues resolved" → "Home page", with its cause and fix.
- New potential issue under "Potential issues" → "Home page": "The Month page's arrows not tried on a phone".
- `doc/Features/Features.md`: nothing moved. It has no item for earlier months.

## Every file changed (9)

Code
- `app/controllers/pages_controller.rb`: `month` reads `?date=` (`requested_date`), never past this month.
- `app/models/dashboard.rb`: `month:` apart from `today`, used by `calendar_weeks` and `month_logs`. `several_splits?` on one line.

Views
- `app/views/pages/month.html.erb`: heading from the chosen month, ‹ › arrows, the month passed to the calendar.
- `app/views/pages/_calendar.html.erb`: `month` value (defaults to today) for the heading, the label and the days outside the month.

Locales
- `config/locales/home.en.yml`: `pages.month.months` "Months".
- `config/locales/home.pt-BR.yml`: `pages.month.months` "Meses".

Tests
- `test/integration/dashboard_flow_test.rb`: the earlier-months test.

Docs
- `doc/Issues/Issues.md`: issue resolved, potential issue added.
- `doc/previous-months.md`: this document.

## Known gaps

- The arrows' 44 px touch size comes from the existing `(pointer: coarse)` rule and was not seen on a phone.
- An earlier month is judged by today's plan for missed and planned days. This is the existing potential issue "Missed days follow today's plan, even in old weeks", which the arrows now make easier to see.
- ‹ has no earliest limit: it keeps going into empty months before the first workout.
