# smooth-page-changes

## Summary

Changing pages felt jumpy and took about half a second per tap. The branch fixes the two causes found:

1. **The slide.** Bootstrap turns on smooth scrolling for the whole page by default. Turbo scrolls each new page to the top (and, on Back, to its saved place), so every page change was drawn at the old scroll position and then glided into place for about 250 ms. Smooth scrolling is now off, and the page lands in one frame.
2. **No sign that a tap was taken.** A link waits for its page (`turbo-cache-control: no-preview`), and Turbo's loading bar only appeared after 500 ms, so for most taps nothing on screen changed until the new page arrived. The bar now shows after 100 ms.

State: `bin/rails test` passes (216 runs, 0 failures), and `bundle exec rubocop` reports no offenses. Measured in headless Chrome at phone width, before and after. Not tried on a real phone.

The branch was created as `claude/app-jumpiness-click-latency-cf8535` and renamed to `smooth-page-changes` before it was pushed.

## Timeline

1. **"Investigate why the app feels so jumpy and when I click it takes 0.5 secs to go to the other page. Read through all the code."** Read the layout, the JavaScript entry point, the global scripts (`back_trail.js`, `bottom_nav.js`, `confirm_dialog.js`, `time_zone.js`), the Stimulus controllers that run on page load, the Turbo settings and the development config. Checked server times in `log/development.log`, then timed every main page in development, signed in. Then measured real taps in headless Chrome over the DevTools protocol. Reported the two causes; nothing was changed.
2. **"Yes, fix it"** (the slide), **then "Both causes please".** Turned off Bootstrap's smooth scrolling and lowered Turbo's loading-bar delay to 100 ms. Ran the tests and rubocop, re-measured in headless Chrome (with and without 300 ms of added latency), and took a phone-width screenshot of the bar while a page loads.
3. **"Start the server".** Ran the worktree's server on port 3005 (bound to 0.0.0.0) and checked it served the new stylesheet (no `scroll-behavior`) and the new JavaScript (`progressBarDelay = 100`).
4. **"Stop the server and finalize the branch".** Stopped it and ran this skill.

## Starting point

- The server was never the problem. Warm pages rendered in 20–80 ms in development (Home 51 ms, a workout day 37 ms, a logged workout 33 ms, a split 79 ms, Splits 19 ms). The 0.3–4 s times in `log/development.log` were first requests after a code change: development mode reloading the code and rebuilding the Sass, which production never does.
- Bootstrap 5.3's `$enable-smooth-scroll` defaults to `true`, which adds `:root { scroll-behavior: smooth }` (under `prefers-reduced-motion: no-preference`) in `_reboot.scss`. The app never overrode it; headless Chrome reported `scroll-behavior: smooth` on `<html>`.
- Turbo 8.0.23's view scrolls with `window.scrollTo(x, y)` (`scrollToTop`, `scrollToPosition`), with no `behavior` option, so the CSS `scroll-behavior` applies and the scroll is animated.
- `app/views/layouts/application.html.erb` has `<meta name="turbo-cache-control" content="no-preview">` (from `bottom-nav-speed`): a link no longer shows its saved copy first, so the old page stays until the new one arrives. Turbo's `progressBarDelay` defaulted to 500 ms. On a phone, Turbo's prefetch on hover does not help, because a tap has no hover before the click.

Measured before the fix, a tap on a recent workout from Home scrolled 204 px down:

| Step | Time after the tap |
|---|---|
| Request sent | 70 ms |
| Response arrives | 216 ms |
| New page drawn (still at 204 px) | 244 ms |
| Slide to the top finished (14 frames) | ~500 ms |

Back from that page: Home drawn at the top in 12 ms, then a slide down to 204 px for 229 ms.

## Changes

### 1. Smooth scrolling off

`app/assets/stylesheets/config/_bootstrap_variables.scss`, with the other general Bootstrap overrides:

```scss
// Off: Turbo scrolls each new page to the top (Back to its saved place), and smooth scrolling
// made every page change glide there for about 250 ms after it was drawn.
$enable-smooth-scroll:   false;
```

Before: every page change drawn at the old scroll position, then a glide of about 250 ms to the top (or, on Back, to its saved place). Short pages that cannot scroll snapped instead, which is why some changes felt fine and others jumped. After: the scroll happens in the same frame the page is drawn.

### 2. Loading bar after 100 ms

`app/javascript/application.js`:

```js
import { Turbo } from "@hotwired/turbo-rails"   // was: import "@hotwired/turbo-rails"
...
// The loading bar after 100 ms, not Turbo's 500: a link waits for its page (no-preview in the
// layout), and a tap must show it was taken while a phone's request is on its way.
Turbo.config.drive.progressBarDelay = 100
```

Before: the bar appeared only on loads of 500 ms or more, so normal taps showed nothing (apart from the lit tab for a tab-bar tap) until the page swapped. After: any load over 100 ms shows the app's existing bar (`.turbo-progress-bar` in `components/_layout.scss`: 2px, `$blue`). Loads under 100 ms still show nothing, so fast pages do not flicker. The same delay also applies to form submissions (Turbo uses one setting for both).

## Decisions

- **Turn smooth scrolling off globally**, rather than overriding `scroll-behavior` only on pages Turbo visits, or patching Turbo's scroll calls. Nothing in the app asked for a glide: `grep` found no `scrollIntoView`, `scrollTo` or `scroll-behavior` in `app/javascript` or `app/assets/stylesheets`. Turbo's own anchor scroll passes its options explicitly.
- **Keep `no-preview`.** Bringing the saved preview back would show something at once, but that is the old copy that then snapped to the fresh page, which `bottom-nav-speed` removed at the owner's request ("no snap between pages being changed"). A quicker loading bar gives feedback without the double draw.
- **100 ms for the bar.** Under 100 ms a load feels instant and a bar would only flicker; above it a tap with no response starts to feel ignored. 100 ms is an assumption, not something measured on the owner's phone.
- **Set it through `Turbo.config.drive.progressBarDelay`.** `Turbo.setProgressBarDelay()` and `session.setProgressBarDelay()` print deprecation warnings in Turbo 8.0.23.
- **No new styles for the bar.** The app already styles `.turbo-progress-bar`.
- **Rejected: server work.** The server answers in 20–80 ms when warm, so making it faster would not change what the owner sees.

## How it works now

- A tap on a link: Turbo sends the request at once. If the page takes over 100 ms, a thin blue bar grows at the top. When the page arrives it is drawn and scrolled to the top in the same frame: no slide.
- Back: Turbo shows its saved copy and puts it at its saved scroll position in one frame.
- To try it: `bin/rails server`, scroll down on Home, tap a recent workout, then press Back.

Measured after the fix, in headless Chrome at 390×844 with touch:

| Case | Before | After |
|---|---|---|
| Home (204 px down) → recent workout, scroll to top | 253 ms glide over 14 frames | 1 frame |
| Back to Home, scroll to 204 px | 229 ms glide | 11 ms, 1 frame |
| Loading bar with 300 ms latency | not shown (load under 500 ms) | shown 101 ms after the request went out, until the page arrived at 376 ms |

## Tests and verification

- `bin/rails test`: 216 runs, 2838 assertions, 0 failures, 0 errors, 0 skips (run after each change and again before committing).
- `bundle exec rubocop`: 58 files, no offenses.
- Headless Chrome (`chrome-headless`, DevTools protocol): taps simulated with touch events at 390×844, signed in with a session cookie built in a `rails runner` for the user with the most logged workouts (nothing written to the database). Timed the Turbo events, sampled `scrollY` every frame, and watched for layout shifts (none) and JavaScript errors (none). A control run that set `scroll-behavior: auto` on the old code gave the same one-frame result, confirming the cause.
- Screenshot at phone width while a page loaded with 1.5 s of latency: the bar shows at the top, above the navbar.
- The worktree's server on port 3005 served the new stylesheet (no `scroll-behavior`) and JavaScript (`progressBarDelay = 100`).
- **Not verified:** a real phone over Wi-Fi, an iPhone in Safari or as a home-screen app, and a real mouse.

## Every file changed

Code (2):
- `app/assets/stylesheets/config/_bootstrap_variables.scss`: `$enable-smooth-scroll: false`, with the reason.
- `app/javascript/application.js`: imports `Turbo` by name and sets the loading-bar delay to 100 ms.

Docs (2):
- `doc/Issues/Issues.md`: under "Issues resolved", General → "Bottom NAV bar", a bullet for this fix; under "Potential issues", General, a new item "Page changes without the slide not tried on a real phone".
- `doc/smooth-page-changes.md`: this document.

## Issue and feature lists

- `doc/Issues/Issues.md`: the jumpiness was reported in this session, not listed as an open issue, so nothing moved. A "Fixed on `smooth-page-changes`" bullet was added to the already resolved "Bottom NAV bar" entry, whose problem ("slow and snappy… no snap between pages") this continues.
- Potential issue added under General: "Page changes without the slide not tried on a real phone".
- `doc/Features/Features.md`: no feature item matched; not touched.

## Known gaps

- Not tried on a real phone. Over Wi-Fi the round trip is longer than the local numbers; the bar shows the wait but cannot shorten it.
- A load that takes just over 100 ms shows the bar for a moment, which may read as a blink.
- Every scroll the page makes now jumps instead of gliding. Nothing in the app wanted a glide, but a later feature that does must pass `behavior: "smooth"` itself.
- Development-mode first requests after a code change are still slow (Sass rebuild, code reload). That only happens on the development server.
