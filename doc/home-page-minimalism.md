# home-page-minimalism

## 1. Summary

The Home page is cut down to "start my workout, log it, done for the day". It now holds four things, in this order on a phone:
1. **Today card:** a small date, today's workout as the page's heading, "Last time" and a full-width Start workout.
2. **Split card:** the active split and its week strip.
3. **Recent workouts:** three one-tap rows.
4. **Calendar:** folded.

On a 390 px phone the page went from 1,927 px to about 1,050 px, and from 50 links and buttons to 30. Across the whole app, boxes and buttons are also rounder: 24px for cards and 14px for controls.

State:
- `bin/rails test` gives 196 runs, 0 failures. Rubocop finds no offenses and brakeman no warnings.
- Checked in headless Chrome at 390, 320 and 1280 px, with a user click-through.
- Not checked: a rest day, and a real phone.

The branch was made by the app as `claude/home-page-ui-minimalism-309606` and renamed to `home-page-minimalism` at finalize time. The audit doc's status line still names the old branch.

## 2. Timeline

1. **Owner:** "reduce the amount of info in the home page but still have all the necessary info", checked with every installed skill for one thing: a clean, minimalist UI. They asked to be told which skills first.
   - Listed five to use: impeccable, apple-design, emil-design-eng, remove-animations, mobile-native.
   - Listed what was skipped and why: design-taste-frontend is for marketing sites, break-ui is about worst-case data, the animation-adding skills go the wrong way, and the code skills don't judge UI.
2. **Owner:** "run /opusplan and start the audit … something I can just start my workout, log my exercises and be done".
   - The session can't switch its own model, so the owner was told to pick opusplan in the model menu.
   - Audit, read-only: the Home page's views and styles were read, and the page was looked at in headless Chrome. The Chrome extension wasn't connected.
   - The check ran on a disposable copy of the dev database (`fitness_app_minimal_audit`, server on port 3002 from this worktree), with the earlier audit's test password set on the copy's users.
   - Each of the five skills was loaded and applied. The result is `doc/design-audit/home-minimalism.md` (12 findings: 3 major, 5 minor, 4 polish), with screenshots of the page before the change.
3. **Owner:** "All 12 and update Impeccable".
   - Ran `npx impeccable update`: v4.10.0 → v4.12.0. It installed hooks into `~/.claude/settings.json` and created `.github/hooks/impeccable.json` in this worktree.
   - Planned the 12 cuts in plan mode; the owner approved the plan.
   - The build was done by a Sonnet sub-agent (CLAUDE.md: implementation runs on Sonnet). The diff was then reviewed, the checks re-run, the page looked at in headless Chrome and clicked through like a user.
4. **Owner:** asked for the admin login. They were given the audit copy's login on port 3002 (test value from `doc/design-audit/evidence/scratchpad/audit-brief.md`). Their own database's password is unknown to the session.
5. **Owner** (screenshot): "When [the calendar] is retracted the text is not centered", and "the borders on all boxes and pills look weird make it more rounded".
   - Planned and approved, then applied directly (three small CSS edits).
   - Folded calendar header centred.
   - App-wide radii: 16 → 24px for cards, 10 → 14px for controls.
6. **Owner:** "finalize this branch". Asked whether `.github/hooks/impeccable.json` goes into the commit; the owner said commit it.

## 3. Starting point

The Home page (`pages/dashboard.html.erb`), on a phone:
- **Heading:** a large date ("Monday, November 30"), and an "Exercises" button for the catalogue (the phone tab bar has no Exercises tab).
- **Today card:**
  - The title, with a small `btn-sm` "Start workout" in its top-right corner.
  - A two-line "Last time · Monday, November 16 · 9 exercises · 27 sets · Upper in U/R/L/U/L".
  - "Show exercises".
- **Active split card:**
  - An indigo ring, the week strip and a "Move a workout" button.
  - "This week": four tiles (Workouts, Exercises, Sets, Top weight), mostly `0 0 0 –`, and a "Show days" fold.
- **Calendar:** open, with a legend.
- **Recent workouts:**
  - Five rows, including "Timer only" and "Nothing logged" ones.
  - Each row was a dropdown, with folds nested three deep: row → "Show exercises" → an exercise pill → its sets.
- **Size:** 1,927 px tall (4,643 px with every fold open), with 50 links and buttons.

Problems the audit found:
- The week was shown three times: the strip, the tiles and the calendar's current week.
- The one action was small and in the hardest spot to reach with a thumb.
- Folds were nested three deep.
- Chrome (borders, rings, header rules) was heavier than the content.

## 4. Changes

### Cut 1: "This week" tiles and day list removed from Home
- Before: `render "week_overview"` in the split card (`_week_overview.html.erb`, 33 lines).
- After: the render is gone, the partial is deleted, and the `.week-overview*` rules are removed from `_dashboard_week.scss`. `.week-summary` stays, because the Month page's `_summary_tiles` uses it.
- Why: it repeated the week strip just above it.
- `Dashboard#week_summary` is kept with a comment that no box shows it, the same as `logs_count` and `sets_count`.

### Cut 2: calendar folded on a phone, open on desktop
- `_calendar.html.erb`: when `foldable`, the toggle renders `collapsed` with `aria-expanded="false"`, and the body is `collapse` without `show`.
- `_dashboard_calendar.scss`: from `lg` up, `#calendar-body.collapse:not(.show) { display: block }` and the chevron is hidden, so the desktop left column keeps the month.
- Why: the month is for review; the week strip already marks planned, missed and extra days.

### Cut 3: Start workout full width at the card's foot
- Before: `link_to … class: "btn btn-primary btn-sm"` inside `.today-header`.
- After: a `<div class="today-foot">` at the end of the card, with `btn btn-primary w-100` (Start workout, or Continue once a set is logged). On a rest day it holds `btn btn-outline-primary w-100` for Cardio or Continue cardio.
- Styles: `.today-foot` padding added; `.today-actions`, `.today-header:has(.today-actions)` and the header's flex layout removed.
- Why: one obvious action, sized for a thumb, within reach of either hand.

### Cut 4: Exercises button moved from Home to the Account page
- Home's `d-md-none` Exercises button is gone.
- `devise/registrations/edit.html.erb` gets `link_to exercises_path, class: "btn btn-light btn-sm"` with the dumbbell icon, first in the button row, for every user.
- On a phone the catalogue now lights the **Account** tab:
  - `(phone && controller_name == "exercises")` was removed from Home's active test in `ApplicationHelper#nav_sections`.
  - `|| controller_name == "exercises"` was added to the Account tab's active test in `shared/_bottom_nav.html.erb`.
- Desktop keeps its "Exercises" navbar link.
- Why: 80 px of the first screen went to something reached from inside a workout anyway (the picker).

### Cut 5: the date merged into the Today card
- Before: `.page-header h1` with "Monday, November 30", and `h2.today-title`.
- After: `<p class="today-date">` "Mon 30 Nov" (`short_date`) above `<h1 class="today-title">` "Upper day".
- With no split (so no Today card), the page keeps a `.page-header h1` with the date, so there is always one h1.

### Cut 6: "Last time" shortened
- Before: `Last time · <link Monday, November 16> · 9 exercises · 27 sets · Upper in U/R/L/U/L` (`.last-counts`, `.last-source`).
- After: `Last time · <link Mon 16 Nov>`. "Show exercises" with last time's heaviest sets stays.

### Cut 7: Recent workouts are 3 rows, one link each
- `Dashboard#recent_logs`: `limit(5)` → `limit(3)`.
- `_recent_workout.html.erb` went from 70 lines to 20: one `li` with `link_to workout_log_path(log, from: "dashboard"), class: "recent-link"`. The link holds the name, "date · sets/time", the chips (rest day, other split; unchanged) and `fa-chevron-right`.
- Deleted: the panel, lift pills, nested set lists, notes and the "Open workout" button.
- `_dashboard_recent.scss`: `.recent-toggle` became `.recent-link`; `.recent-panel`, `.recent-counts`, `.recent-notes`, `.recent-open`, `.lift-pill*` and `.lift-sets` were removed.

### Cut 8: Recent workouts leaves out empty workouts
- `Dashboard#recent_logs` adds `.with_entries`, the scope "Last time" already used.
- History still lists these workouts, with "Timer only" or "Nothing logged".
- This changes the earlier rule "History and Recent workouts still list such a workout"; the owner approved it.

### Cut 9: "Move a workout" became a quiet header link
- A `button.link-quiet` "Move" (opens `#move-workout`) sits in the split card header beside "Change", when `movable_days.any?`.
- `_week_moves.html.erb` keeps only "Moved this week · Back to the plan".
- `fa-arrows-left-right` was removed from `$fa-used-icons`, since nothing uses it now.
- New rule in `components/_cards.scss`: `button.link-quiet { padding: 0; border: 0; background: none; color: $blue; }`, so the button looks like the "Change" link. This wasn't in the plan; the sub-agent added it.

### Cut 10: no active ring on Home's split card
- `card split-card h-auto` without `is-active`. The Splits page keeps its ring.

### Cut 11: card headers without a rule, on Home
- The page is wrapped in `<div class="home">`.
- `_dashboard_today.scss`: `.home .card-header { border-bottom: 0; padding-bottom: 0; }`.

### Cut 12: an empty account shows only "Create your first split"
- The calendar renders only `if split`. Recent workouts renders only `if dashboard.recent_logs.any?`, and its "No workouts logged yet" empty state is gone.
- A user whose splits were deleted but who has workouts still sees Recent workouts.
- Recent is now before the calendar in the page source. The calendar keeps `order-lg-1`, so desktop shows it on the left, and Recent gets `offset-lg-5` only when there is a split.

### Follow-up: folded calendar header centred
- `.home .card-header { padding-bottom: 0 }` left the folded calendar's title 1rem from the top and 0 from the bottom.
- The existing rule `.calendar-card .card-header:has(+ .collapse:not(.show))` now adds `padding-bottom: 1rem` below `lg` (phone only).
- Measured: 16 px above and below the title.

### Follow-up: rounder corners, app-wide
- `config/_bootstrap_variables.scss`:
  - `$border-radius-sm` and `$border-radius`: `.625rem` → `.875rem` (10 → 14px). These cover buttons, inputs, menus and the tab bar's pill.
  - `$border-radius-lg`, `-xl`, `-xxl` and `$card-border-radius`: `1rem` → `1.5rem` (16 → 24px). These cover cards, modals, the confirm box and flash cards.
- `components/_cards.scss`: `.card-footer`'s hard-coded `0 0 1rem 1rem` → `0 0 $card-border-radius $card-border-radius`.
- Chips were already full pills (999px) and are unchanged.

### Docs
- `CLAUDE.md` code map lines updated: the Home page, Today box, split card and Recent workouts, Exercises on a phone, and the three radii (14px controls, 24px cards, pill).
- `doc/design-audit/home-minimalism.md`: the audit, with a status line.

### Tooling
- `.github/hooks/impeccable.json`: a GitHub Copilot hook created by `npx impeccable update`. It runs Impeccable's checker after edits, and only if Impeccable is installed. Committed at the owner's request.

## 5. Decisions

- **Calendar folded on a phone rather than moved off Home.** Folding keeps the missed-day links for logging a forgotten workout. Moving the calendar to History or the Month page was the rejected alternative.
- **Desktop calendar always open, through CSS.** The rejected alternative was JavaScript, or a different partial per width. The cost is a fold button that does nothing on desktop (see Known gaps).
- **Exercises moved to the Account page, not the Splits page.** On a phone, Account is where the other "manage" links live (admin pages, log out).
- **`Dashboard#week_summary` kept rather than deleted.** It is tested in `dashboard_test.rb`, and the owner has kept unshown totals before (`logs_count`, `sets_count`).
- **Radii changed through the tokens, so app-wide.** The owner said "all boxes and pills", and the app keeps a single set of radii.
- **The values 24px and 14px were chosen by the session.** Assumption: the owner can ask for other values; they are in one place.
- **The audit doc and its "before" screenshots are committed.** They follow the earlier design audit, whose evidence is in the repo.
- **The branch was renamed only at finalize time**, so the app's worktree tracking wasn't disturbed mid-work.

## 6. How it works now

Home on a phone, top to bottom:
1. **Today card:**
   - "Mon 30 Nov" over **Upper day** (the page's h1), with "Moved from …" under it when the workout was moved.
   - "Last time · Mon 16 Nov" (a link to that workout), or "Logged today · 1 exercise · 1 set · top 40 kg" once today has sets.
   - "Show exercises" (folded).
   - **Start workout**, or **Continue**, full width at the bottom.
   - On a rest day: the "Show workouts" fold, then a full-width **Cardio** (or Continue cardio).
2. **Split card:** the split's name, with "Move" and "Change" on the right, then the week strip. "Moved this week · Back to the plan" shows only when a workout was moved.
3. **Recent workouts:** the last 3 workouts with a set or a cardio row. Each row is one link to its workout ("Upper · Mon 30 Nov · 1 set" plus chips). "History" is in the header.
4. **Calendar:** one row, "November 2026 ⌄ · Month", which opens to the month.

Elsewhere:
- **No split:** the date heading and "Create your first split" only.
- **Desktop:** the calendar is open in the left column; Today, the split card and Recent are on the right.
- **Exercises:** the Account page has an "Exercises" button; on a phone the catalogue lights the Account tab.

To try it:
```bash
bin/rails server
```
Open `/` at phone width.

## 7. Tests and verification

- `bin/rails test`: 196 runs, 2450 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: 58 files, no offenses.
- `bundle exec brakeman`: no warnings.
- `test/lib/seed_data_test.rb`: 4 runs, 0 failures.

Tests changed. The owner approved the change, and each updated assertion checks the new behaviour:
- `dashboard_flow_test.rb`:
  - The week overview is absent.
  - A recent row is one `a.recent-link` with a chevron and no panel.
  - `.today-date` and `h1.today-title`, with no `.page-header`.
  - Last-time links read "Mon 9 Nov" and similar, with no `.last-counts` or `.last-source`.
  - The calendar is folded.
  - No `.is-active` on Home.
  - Start workout and Continue are `.today-foot a.btn-primary.w-100`.
  - Chip selectors use `.recent-link`.
  - New tests: at most 3 recent rows, a timer-only workout left out, and no split means no calendar and no Recent.
  - One set was added to the data of the two chip tests and the long-name test. Without it, `with_entries` would leave those workouts out, and the tests would no longer check what they were written for.
- `cardio_flow_test.rb`: the Recent row shows "· 30 min"; Cardio and Continue cardio are in `.today-foot`; the week totals check reads the Month page.
- `polish_data_flow_test.rb`: Home's Recent shows no "Timer only" or "Nothing logged"; History's checks are unchanged.
- `week_moves_flow_test.rb`: the header's `button.link-quiet` "Move", and `.today-date` with the h1.
- `navigation_flow_test.rb`: the catalogue lights Account; the Exercises button is on the Account page, not Home.
- `splits_flow_test.rb`: Home's split card is checked without `.is-active` (the Splits page's ring is untouched).

Headless Chrome (port 3002, on the database copy):
- **Phone:** 390×844 first screen and full page (1,052 px, 30 links and buttons). 320 px: no horizontal overflow.
- **Desktop:** 1280, calendar open on the left.
- **No-data user:** only "Create your first split".
- **Click-through:**
  - Start workout opens today's workout.
  - The picker added an exercise, and a set was added; Home then shows Continue and "Logged today".
  - Move opens its pop-up.
  - The calendar opens from its fold.
  - A recent row opens its workout.
  - Account → Exercises opens the catalogue with the Account tab lit.
  - "Show exercises" opens last time's 9 lifts.
- **Rounder corners:** cards measure 24px and buttons 14px. The folded calendar title sits 16 px from the top and 16 px from the bottom. Home and the "Add exercises" pop-up were looked at.

Not verified:
- A rest day on the new page (the copy's today is a training day).
- A moved workout's "Moved from …" line.
- A real phone.
- A screen reader.
- The new corners on pages other than Home and the picker.

## 8. Every file changed (33)

App:
- `app/views/pages/dashboard.html.erb`: `.home` wrapper, no date header when there is a split, Move in the split header, no `is-active`, no week overview, no Exercises button, Recent only with rows, calendar only with a split.
- `app/views/pages/_today_box.html.erb`: date line and h1 title, short "Last time", buttons in `.today-foot`.
- `app/views/pages/_recent_workout.html.erb`: one link per row; panel and pills deleted.
- `app/views/pages/_week_moves.html.erb`: only "Moved this week · Back to the plan".
- `app/views/pages/_week_overview.html.erb`: deleted.
- `app/views/pages/_calendar.html.erb`: starts folded when foldable.
- `app/views/devise/registrations/edit.html.erb`: Exercises button on the Account page.
- `app/views/shared/_bottom_nav.html.erb`: the catalogue lights the Account tab.
- `app/helpers/application_helper.rb`: the catalogue no longer lights Home on a phone.
- `app/models/dashboard.rb`: `recent_logs` uses `with_entries` and `limit(3)`; comment on `week_summary`.
- `app/assets/stylesheets/pages/_dashboard_today.scss`: `.today-date`, `.today-foot`, `.home .card-header`; old header and actions rules removed.
- `app/assets/stylesheets/pages/_dashboard_calendar.scss`: open from desktop width, centred folded header on a phone.
- `app/assets/stylesheets/pages/_dashboard_recent.scss`: `.recent-link`; panel and pill rules removed.
- `app/assets/stylesheets/pages/_dashboard_week.scss`: week overview rules removed.
- `app/assets/stylesheets/components/_cards.scss`: `button.link-quiet` rule; card footer follows `$card-border-radius`.
- `app/assets/stylesheets/config/_bootstrap_variables.scss`: radii 14px controls, 24px cards.
- `app/assets/stylesheets/application.scss`: `arrows-left-right` removed from the icon subset.

Tests:
- `test/integration/dashboard_flow_test.rb`, `cardio_flow_test.rb`, `navigation_flow_test.rb`, `polish_data_flow_test.rb`, `splits_flow_test.rb`, `week_moves_flow_test.rb`: as described in section 7.

Docs and tooling:
- `CLAUDE.md`: code map lines for the new Home, Exercises on Account, and the radii.
- `doc/home-page-minimalism.md`: this file.
- `doc/design-audit/home-minimalism.md`: the minimalism audit.
- `doc/design-audit/evidence/home-minimalism/` (5 PNGs): the Home page before the change (phone first screen, full, all folds open, no-data user, desktop).
- `doc/Issues/Issues.md`: one item resolved, five potential issues added.
- `.github/hooks/impeccable.json`: the Copilot hook from the Impeccable update.

`db/seeds/data.yml` is unchanged: `bin/rails seed:dump` found nothing new (2 users, 3 splits, 6 workouts, 48 sets).

## 9. Features, issues and known gaps

`doc/Features/Features.md` is unchanged: its open sections (General, Home page, Calendar, Exercise page) hold no items.

`doc/Issues/Issues.md`:
- **Moved to "Issues resolved" (Exercise page):** "The Cardio tile of the week comes and goes". The week overview it lived in is gone from Home.
- **Potential issues added, Home page:**
  - The new Home page not seen on a rest day or a real phone.
  - The desktop calendar keeps a fold button that does nothing.
  - "Last time" no longer says where it came from.
  - Recent workouts leaves out a workout with nothing logged.
- **Potential issue added, General:** rounder corners checked on two pages only.
- **Left in place, partly helped by this branch:**
  - "A workout with nothing in it still shows in some places": Recent is fixed, but `movable_days` still counts empty workouts.
  - "An empty Cardio workout reads '0 sets'": gone from Recent, still in History.
  - "The Home page seen only on a rest day": now seen on a training day and for a user with no split, but not on a rest day or a real phone.

Known gaps:
- **Desktop calendar toggle:** the month name is still a collapse button with `aria-expanded="false"` while CSS shows the calendar; a screen reader hears "collapsed".
- **Week strip at 320 px:** the labels shorten to "Up…" and "Lo…". This was already so before this branch; the strip is unchanged.
- **Audit doc status line:** it names the old branch, `claude/home-page-ui-minimalism-309606`.
- **Test database and server:** the disposable `fitness_app_minimal_audit` database and its port 3002 server were made for this work. The server is stopped when the worktree is removed; the database is left for the owner to drop (`dropdb fitness_app_minimal_audit`).
