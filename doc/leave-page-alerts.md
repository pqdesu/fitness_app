# leave-page-alerts

## 1. Summary

Back inside the app (the browser's Back, Android's back button, a swipe back) now asks the same questions as the app's own links:
- **On a workout's page while its timer is paused:** Keep paused / Stop timer. It does not ask when Back lands on one of that workout's own exercises.
- **On an exercise page while a rest or cardio timer runs:** Stay here / Stop timer.

The box holds the move. Leave goes back, and Stay or closing the box keeps the page. A new early listener, `app/javascript/back_guard.js`, does this, with no extra history entries. Closing the tab or reloading still does not ask, as the owner chose.

- `bin/rails test`: 234 runs, 2990 assertions, 0 failures (no Ruby changed). Rubocop and brakeman are clean.
- Checked in Chrome on a desktop window, Back by `history.back()` and by the browser's own Back. The owner then tried it on the worktree server.

## 2. Timeline

1. The owner finalized fix 7 (`cardio-form-stays-open`, PR #62) and asked to move on, to fix 8 of the 16. The handoff marked it "owner decision needed".
2. Plan mode. The code was read first: both alerts listen to clicks and submits only, and Turbo handles Back with its own `popstate` listener. Three options were put to the owner:
   - accept the gap and close the issue;
   - the browser's `beforeunload` box, which never fires for Back inside the app, never shows on iPhone, and only sometimes on Android;
   - catching Back in the app.
   The owner chose **catch Back in the app**. The plan was approved.
3. First version: each alert listened to `popstate` in the capture phase. Chrome showed that Turbo still drew the previous page, with the box over it: listeners on `window` run in the order they were added, whatever their phase, and Turbo adds its own at startup. Checked with a test event in Chrome 158.
4. Second version: one listener in `back_guard.js`, imported first in `application.js` so it is added before Turbo's. It asks the alert on the page. Checked in Chrome (section 7).
5. The owner tried it on port 3001 and asked to finalize it and move on.

## 3. Starting point

- `rest_alert_controller.js` asked "Did you forget to stop your rest timer?" before a link of the app left the exercise page. `timer_alert_controller.js` asked "Your timer is paused" before a link left a workout's page (except links into `[data-stays-in-workout]`). Both listen to `click` and `submit` on `window` only.
- Back inside the app is a history move. The address changes first, then Turbo's `History#onPopState` (turbo-rails 2.0.23, `addEventListener("popstate", …)` on `window`) draws the previous page as a restoration visit. No click happens, `beforeunload` does not fire, and Turbo sends no cancelable `turbo:before-visit` for history moves. So Back left with the rest running or the timer paused, without a word.

## 4. Changes

### `app/javascript/back_guard.js` (new)

One `popstate` listener, added when the module loads, and a set of "askers":

```js
export function onBack(ask)   // ask() → null (let Back through) or a promise: true leave, false stay
window.addEventListener("popstate", (event) => {
  if (passing) return                          // the move handed back to Turbo
  if (returning) { returning = false; event.stopImmediatePropagation(); return }   // a "stay"
  for (const ask of askers) {
    const answer = ask()
    if (!answer) continue
    event.stopImmediatePropagation()           // Turbo does not draw the page before
    answer.then((leave) => {
      if (!leave) { returning = true; history.forward(); return }
      passing = true
      try { window.dispatchEvent(new PopStateEvent("popstate", { state: event.state })) } finally { passing = false }
    })
    return
  }
})
```

- **Leave:** the same popstate is sent again. Turbo reads `event.state` and `window.location`, which already point at the page before, and draws it as a normal Back.
- **Stay:** `history.forward()` puts the address back on this page. That popstate is stopped too, so Turbo does not redraw the page the user is on.

### `app/javascript/application.js`

`import "back_guard"` is the first import, with a comment saying why. Listeners on `window` run in the order they were added, so this one has to come before Turbo's.

### `config/importmap.rb`

`pin "back_guard"`.

### `app/javascript/controllers/timer_alert_controller.js`

- `connect` remembers the page's path and registers `onBack(() => this.back())`. `disconnect` removes it.
- `back()` returns null unless the timer is paused, the page is a leave page (`leave: true`), the box is not already open, and the new address is another page that is not one of this workout's own exercises (`ownExercise(path)`: a link inside `[data-stays-in-workout]` with that path).
- Otherwise it opens the existing `ask("leave")` box. Stop timer sends `DELETE` to the timer first, Keep paused just leaves, and closing stays.

### `app/javascript/controllers/rest_alert_controller.js`

- The same `connect`/`disconnect` and `back()`. It asks only while a timer runs (`[data-rest-running]`) and the address is another page. Stop timer PATCHes every running timer and then leaves. Stay here or closing stays.
- To share code with the link case:
  - the box-opening part of `hold` became `ask(text)`, which resolves with the chosen button or null;
  - `running()` lists the running timers;
  - `forgotText()` gives the rest or cardio texts.
  The link and Add set behaviour are unchanged.

## 5. Decisions

- **Catch Back in the app** was the owner's choice, over accepting the gap or the browser's `beforeunload` box (section 2).
- **Hold the move instead of adding a history entry.** A "trap" entry (a duplicate of the page pushed on load) was considered and rejected:
  - Turbo replaces the entry's state on a refresh, so the trap gets lost;
  - leaving by a link leaves the trap behind in history;
  - the app's own back arrow and `back_trail.js` would see an extra step.
  Holding the move adds nothing to history.
- **One early listener rather than one per alert.** Only a listener added before Turbo's can stop it, and the alerts connect after Turbo has started.
- **No question on Back to the workout's own exercises,** matching the link rule (`[data-stays-in-workout]`). After a popstate the destination is known, so it can be checked.
- **No `beforeunload`.** Closing the tab or reloading does not ask, as the owner accepted.

## 6. How it works now

| Page and state | Back |
|---|---|
| Workout page, timer paused | box: Keep paused (leaves, still paused) · Stop timer (stops it, leaves) · close (stays) |
| Workout page, Back onto one of its exercises | no box |
| Exercise page, rest or cardio timer running | box: Stay here (stays) · Stop timer (saves the rest on the last set, leaves) |
| Anything else | Back as before |

What is not covered:
- Closing the tab or reloading.
- Back from the first page the tab opened. That page and the one before it are different documents, so the browser navigates and no page script can hold it. In normal use the app loads once and then moves by Turbo, so Back stays inside the page.

## 7. Tests and verification

- `bin/rails test`: 234 runs, 2990 assertions, 0 failures. JavaScript only: the Minitest tests do not run it, so no test was added.
- `bundle exec rubocop`: no offenses. `bundle exec brakeman`: 0 warnings.

In Chrome 158, with the server from the worktree on port 3001, signed in as the dev admin, on today's Lower (Barbell row and Treadmill). The pages were moved between with Turbo visits, as the app does:

1. **First version:** paused, then Back. The box opened but Turbo drew Home underneath. A test event showed registration order, not phase, decides on `window`. This led to the rewrite.
2. **Paused, then Back:** the page stayed on Lower and the box asked Keep paused / Stop timer, with the address on `/`. Closing the box put the address back on the workout, same document.
3. **Back, then Keep paused:** Home, timer still paused.
4. **Workout, exercise, the app's back arrow, then browser Back** onto that exercise: no box.
5. **Back, then Stop timer:** Home, and the workout's timer card read `is-finished`.
6. **Back from the finished workout:** Home at once, no box.
7. **Barbell row, Start rest, then Back:** "Did you forget to stop your rest timer?" with Stay here / Stop timer. Stay here kept the page with the rest running. Back, then Stop timer saved 0:08 on the set and went Home. Forward afterwards worked.
8. **The existing link case:** rest running, then the Home link asked. Stay here stayed, and Stop timer left.
9. **The browser's own Back** (the browser tool's history back) with a rest running: the page stayed and the box asked. Stop timer went Home.

The Chrome check changed the shared development database: the dev admin's Lower of Wed 9 Dec 2026 has its timer stopped, and Barbell row's set has rests from the checks.

Not verified: a phone (Android's back button, an iPhone swipe, where Safari's animation may show the page before for a moment before the box), and other browsers.

## 8. Every file changed (7)

- `app/javascript/back_guard.js`: new, the early Back listener.
- `app/javascript/application.js`: imports it first.
- `config/importmap.rb`: pins it.
- `app/javascript/controllers/timer_alert_controller.js`: asks on Back while paused.
- `app/javascript/controllers/rest_alert_controller.js`: asks on Back while a timer runs; `ask`, `running` and `forgotText` split out.
- `doc/Issues/Issues.md`: both issues moved to "Issues resolved", and one potential issue added.
- `doc/leave-page-alerts.md`: this document.

## 9. Known gaps

- **It depends on Turbo's Back handling** (turbo-rails 2.0.23) and on the import order. If Turbo adds its listener earlier or reads history differently, Back stops asking or "leave" may not change the page. Recorded as a potential issue.
- Closing the tab or reloading does not ask (the owner's choice).
- Not tried on a phone. The owner reports phone problems themselves.

Items moved in `doc/Issues/Issues.md`: "Leaving with a rest running only asks on the app's links" (Potential issues, Home page) and "The paused-timer alert only covers the app's own links" (Potential issues, General) moved to "Issues resolved", Exercise page. Potential issue added: "Back's alerts depend on how Turbo handles Back" (General).
