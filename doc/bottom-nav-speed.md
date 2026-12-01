# Bottom nav bar: a tab answers at once, one page swap

Branch `bottom-nav-speed`, from `master` at `2dcd18c` (after pull request 41, `workout-page-equipment`). The worktree started on the generated name `claude/bottom-nav-bar-issue-679c21`; it was renamed before anything was pushed.

## 1. Summary

The owner's issue (Issues.md, "Bottom NAV bar"): switching tabs on a phone feels slow, and the page "snaps" when it changes, although the tabs are only links.

The server was not the slow part: it answers the tab pages in 30–80 ms. The delay and the snap came from what the phone does with a tap. Two changes:

- **The tapped tab lights at once.** Before, the blue pill moved only when the new page arrived from the server. A small script now moves it on the tap itself, and the page that arrives has the same tab lit, so the bar does not change again.
- **A tab change draws the page once.** Before, Turbo first showed its saved copy of a tab visited earlier, then swapped in the fresh page when it arrived: two renders, and anything that differed jumped. That preview is now off. The browser's Back still shows its saved copy at once.

**State:**
- `bin/rails test`: 211 runs, 2677 assertions, 0 failures, 0 errors.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Checked in headless Chrome at 390 × 844 with touch and 800 ms of added network delay.
- Not tried on a real phone.

## 2. Timeline

1. **"Investigate the issue for Bottom Nav bar on Issues.md."** Ran the `investigate-issues` skill on master (`2dcd18c`). Read-only. It traced the issue to the client side (section 3) and asked where the owner uses the app (Heroku or the dev server from the phone); that question is still open.
2. **"Yes, fix it."** Planned in plan mode (approved), then:
   - Renamed the branch to `bottom-nav-speed` (CLAUDE.md: no `claude/` prefix, no digits).
   - Added `app/javascript/bottom_nav.js` and the `no-preview` meta tag.
   - Tests, rubocop, brakeman.
   - Checked in headless Chrome. The check found a bug in the first version (Back showed the wrong tab lit); fixed and checked again (section 4.1).
   - Left a server from the worktree on port 3005 for the owner.
3. **"Yes, finalize."** This document, Issues.md, the commit and the pull request.

## 3. Starting point

What happened on a tap, on master:

1. Each tab is a plain `link_to` in `app/views/shared/_bottom_nav.html.erb`. Which tab is lit is decided by the server (`ApplicationHelper#nav_sections`, `app/helpers/application_helper.rb:99`), so the pill could only move once the new page had arrived.
2. Turbo 8 (turbo-rails 2.0.23) loads a link early only on `mouseenter` (a mouse resting on it), after 100 ms. On a phone that never happens before the tap, so the request starts only when the tap ends.
3. Turbo's loading bar appears only after 500 ms, so for that long the only sign of the tap was the tab shrinking slightly while pressed (`scale(.96)`, `_bottom_nav.scss:30`).
4. The tab bar sits inside `<body>` (`application.html.erb:43`), which Turbo replaces on each visit. The pill did not slide to the new tab, because its `.15s` transition never runs on a brand-new element: it jumped.
5. No page turned off Turbo's preview (`turbo-cache-control` was used nowhere). For a tab visited before, Turbo first drew the copy it saved when you left that tab, then swapped in the fresh page. Anything that differed jumped: a calendar folded or unfolded, a running clock, a flash card sliding in again.

Server times, read from the main folder's `log/development.log`:

| Page | Typical time (warm) |
|---|---|
| `/splits` | 30–40 ms |
| `/workout_logs` | 20–135 ms |
| `/` (Home, 19 queries) | 50–80 ms |
| `/users/edit` | 35 ms |

The rare 3–13 s entries for `/` run 0 queries: development mode rebuilding the stylesheet after a code change, not normal use.

## 4. Changes

### 4.1 The tapped tab lights at once (`app/javascript/bottom_nav.js`, new)

Before: nothing in the tab bar changed until the server's page arrived.

After:

```js
let litAtLoad = null // the tab the server lit (or none), put back before Turbo saves the page for Back

function light(tab) {
  for (const item of document.querySelectorAll(".bottom-nav-item")) {
    item.classList.toggle("active", item === tab)
    if (item === tab) item.setAttribute("aria-current", "page")
    else item.removeAttribute("aria-current")
  }
}

document.addEventListener("turbo:load", () => {
  litAtLoad = document.querySelector(".bottom-nav-item.active")
})

document.addEventListener("turbo:click", ({ target }) => {
  const tab = target.closest(".bottom-nav-item")
  if (tab) light(tab)
})

document.addEventListener("turbo:before-cache", () => light(litAtLoad))
```

- `turbo:click` fires on the tap, before any request. The tab gets `active` and `aria-current="page"`, the same class and attribute the server draws. The existing `.15s` colour and pill transitions in `_bottom_nav.scss` then animate the change.
- **The bug the browser check found, and its fix.** The first version had only the `turbo:click` handler. Turbo saves the old page for the browser's Back just before it draws the new one, so the saved copy of Splits had History lit, and going Back showed Splits with the History tab lit. Now `turbo:load` remembers the tab the server lit (or none), and `turbo:before-cache`, which Turbo fires just before saving, puts that tab back. Turbo draws the new page in the same frame, so the old tab never shows again: the per-frame check in section 7 saw only the tapped tab from the tap to the new page.
- It is loaded like the other plain modules: `pin "bottom_nav"` in `config/importmap.rb` and `import "bottom_nav"` in `app/javascript/application.js`, after `back_trail`.

### 4.2 One page swap per link (`app/views/layouts/application.html.erb`)

Before: no `turbo-cache-control` meta, so Turbo showed a preview from its cache on every link to a page visited before.

After, in the `<head>` after `csp_meta_tag`:

```erb
<%# A link shows the page once, when it arrives: no saved copy first, which then jumped to the
    fresh page. The browser's Back still shows its saved copy at once. %>
<meta name="turbo-cache-control" content="no-preview">
```

- Turbo still saves each page. `no-preview` only stops a link visit from drawing that copy first; a Back or Forward visit ("restore") still draws it straight away (`getCachedSnapshot` in Turbo returns the copy for `restore` whatever `isPreviewable` says).
- It applies to every page, not just the tabs. That also stops the stale copies that flashed elsewhere (a timer showing an old time for a moment, sets a moment out of date).

## 5. Decisions

- **Light the tab on `turbo:click`, not on `touchstart`.** `touchstart` would be earlier, but a finger that slides off the tab would leave the wrong tab lit. The press scale already answers the touch itself.
- **Keep the tab bar a normal part of the page** rather than `data-turbo-permanent`. Once the bar already shows the tapped tab, the new page's bar is identical, so there is nothing to keep.
- **Turn off the preview rather than keep it.** The preview made a revisited tab appear at once, but with old content that then jumped to the new: the "snap" in the issue. The owner asked for no snap; the lit tab is now the instant answer.
- **Rejected: loading a tab when the finger first touches it.** Turbo's own early loading waits 100 ms after the pointer arrives, about as long as a tap, so faking a `mouseenter` on `touchstart` would gain under 50 ms for a hack.
- **Rejected: a crossfade between pages (view transitions).** It would also fade every form save and every morph refresh (adding a set, dragging an exercise), and the page ignores taps while it fades, which slows down logging sets.
- **Rejected: showing Turbo's loading bar sooner.** With the tab lit on the tap, the tap is already answered; the bar still shows after 500 ms on a slow connection.
- **Assumption:** most of the wait the owner feels is the trip from the phone to the server. Where the phone connects (Heroku, which sleeps when idle, or the dev server through WSL) was asked and not yet answered.

## 6. How it works now

On a phone (under 768 px, where the tab bar shows):

1. Tap a tab: it turns blue with its pill at once; the other tabs go grey.
2. The old page stays until the new one arrives (Turbo's loading bar appears if that takes more than 500 ms), then the new page is drawn once, with the same tab lit.
3. Browser Back: the previous page appears at once from Turbo's saved copy, with its own tab lit.

From tablet width up the tab bar is hidden; the top navbar's links behave as before, apart from the preview change, which is everywhere.

To try it:

```bash
cd .claude/worktrees/bottom-nav-bar-issue-679c21
bin/rails server -p 3005 -b 0.0.0.0
```

This branch has no migrations, so it runs on the shared development database.

## 7. Tests and verification

- `bin/rails test`: 211 runs, 2677 assertions, 0 failures, 0 errors, 0 skips. The tests do not run JavaScript, so they do not cover the new script.
- `bundle exec rubocop`: 58 files, no offenses. `bundle exec brakeman`: no warnings.
- **Headless Chrome** (`chrome-headless`, driven over DevTools), 390 × 844, mobile and touch emulation. It used a throwaway database (`fitness_nav_check`: schema load and `db:seed`), deleted afterwards, so the shared development database was not touched. Network delay set to 800 ms. Results:

| Tap | Lit 150 ms after the tap | Lit after load | Renders | Frames (lit tab per frame) |
|---|---|---|---|---|
| Splits (first visit) | Splits | Splits | 1 | Splits |
| History (first visit) | History | History | 1 | History |
| Account (first visit) | Account | Account | 1 | Account |
| Home (revisit) | Home | Home | 1 | Home |
| Splits (revisit) | Splits | Splits | 1 | Splits |
| History (revisit) | History | History | 1 | History |
| Back to Splits | — | Splits | from the saved copy | 14 ms with 800 ms delay |

  The "Frames" column logged the lit tab on each animation frame from the tap to the new page; a single entry means the bar never flashed back to the old tab.
- **Not verified:**
  - On a real iPhone or Android phone.
  - The tab lighting from today's workout page, where Home is the lit tab (`todays_workout_page?`); the code path is the same.
  - The time from the owner's phone to the server.

## 8. Every file changed

Code (4 files):
- `app/javascript/bottom_nav.js` (new): lights the tapped tab on `turbo:click`, puts the server's tab back on `turbo:before-cache`.
- `app/javascript/application.js`: imports `bottom_nav`.
- `config/importmap.rb`: pins `bottom_nav`.
- `app/views/layouts/application.html.erb`: `turbo-cache-control: no-preview` meta tag, with a comment.

Docs (2 files):
- `doc/bottom-nav-speed.md` (new): this document.
- `doc/Issues/Issues.md`: the "Bottom NAV bar" issue moved to "Issues resolved" › General with a "Fixed on" note; three potential issues added under Potential issues › General.

## 9. Known gaps

- Not tried on a real phone.
- The trip from the phone to the server is unchanged. If the app on the phone is Heroku and the dyno sleeps, the first tap after a pause still waits several seconds.
- With no preview, a link to a page visited before waits on the old page until the new one arrives, instead of showing the old copy at once (everywhere, not just the tabs).
- The Back copy relies on `turbo:before-cache` firing just before Turbo saves the page, as it does in turbo-rails 2.0.23.

Added to `doc/Issues/Issues.md` › Potential issues › General:
- "Tab bar speed fixes not tried on a phone"
- "A link waits on the old page instead of showing a saved copy"
- "The saved copy for Back relies on the tab being put back"
