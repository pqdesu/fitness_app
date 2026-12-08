# Issues

# Potential issues

Risks a branch knowingly left behind: not seen as a bug yet, but they could become one. Each says which branch it comes from. When one is seen for real it moves up to the open issues; when it is fixed it moves to "Issues resolved".

## Home page

### The Month page's arrows not tried on a phone

- From `previous-months`: the Month page's arrows are `btn-sm` icon buttons, 44px on a touch screen through the `(pointer: coarse)` rule in `_layout.scss`, compact with a mouse (like the pagination arrows). Checked in Chrome at 390px with a mouse only, not on a phone. An earlier month is judged by today's plan for missed days (see "Missed days follow today's plan, even in old weeks"), which the arrows now make easy to see.

### Calendar numbers not checked on an iPhone

- From `calendar-number-centring`: the centring was measured in Chrome at 390px wide. Not verified in Safari on an iPhone, which can round half pixels differently; if a number still looks low there, the circle's own height is the next thing to check.

### A very heavy top weight is shown smaller and broken after its comma

- From `design-audit-polish`: the "This week" and Month "Top weight" tiles are a quarter of the card wide. A top weight of 10,000 kg or more (more than seven characters, such as "99,999.125") is shown a size smaller and may break onto a second line after its thousands comma ("99," / "999.125") so the page does not scroll sideways. Real weights never get there; seen only with the audit's test value.

### The Home page seen only on a rest day, in headless Chrome

- From `today-dashboard-consolidation`: the merged Home page was checked at 390 px and 1280 px in headless Chrome, on a rest day only (the development data's Tuesday). Not seen: a day with a planned workout (Start workout or Continue beside the title, today's sets), a user with no split, and a real phone. On a phone the Exercises button sits on its own line under the long date heading. From desktop width, Recent workouts sits under the right column, so a calendar taller than the Today box and the split card together would leave a gap above it; not seen with real data.

### Folded boxes close after a move

- From `audit-major-fixes`: Move a workout and Back to the plan reload the Home page in place and keep the scroll, but the page is replaced, not morphed, so an opened "This week", Recent workout row or folded calendar closes again. Chosen so the Move pop-up keeps working; not seen as a problem yet.

### Missed days follow today's plan, even in old weeks

- From `calendar-month-and-missed-days`: a day is "planned" or "missed" by the active split's plan with that week's moves. A week trained under an earlier split, or before a weekday was changed, is judged by today's plan, so it can show a missed (dotted) day that was never planned then, or an off-plan ring on a day that was. Not verified on real old data beyond the November sample.

### A workout with nothing in it still shows in some places

- From `calendar-month-and-missed-days`: the calendar, "This week" and the workout totals ignore a workout with no exercise and no timer, but Recent workouts, "Last time" and "Move a workout" (`Dashboard#movable_days`) still count it, so Friday's empty Upper still reads "0 sets" in Recent workouts and a workout moved off an empty log is refused as "already trained".

### The calendar's day hover and missed-day links not tried on a real mouse and phone

- From `calendar-month-and-missed-days`: headless Chrome reports no hover, so the halo was only checked by forcing its rule on (the rule's `(hover: hover)` wrapper itself was not exercised). Tapping a missed day on a real phone, and the dotted look at 390 px on a real screen, were not tried.

### The new Home page not seen on a rest day or a real phone

- From `home-page-minimalism`: the trimmed Home page was checked in headless Chrome at 390, 320 and 1280 px on a training day (Start workout, then Continue after a set) and for a user with no split. Not seen: a rest day, where Cardio is now a full-width button at the card's foot under "Show workouts", a moved workout ("Moved from …" under the title), and a real phone (thumb reach of the new button).

### The desktop calendar keeps a fold button that does nothing

- From `home-page-minimalism`: the calendar starts folded (for the phone) and from desktop width CSS shows it anyway and hides the chevron. The month name is still a collapse button with `aria-expanded="false"`, so a screen reader hears "collapsed" for a calendar that is shown, and a click toggles nothing visible. Not tried with a screen reader.

### "Last time" no longer says where it came from

- From `home-page-minimalism`: the line is now "Last time · Mon 16 Nov". It used to add "Legs in PPL" or "from a deleted split" when last time's session came from another split or workout name (Legs and Lower count as one). Now that only shows on the workout's own page, after the tap.

### Recent workouts leaves out a workout with nothing logged

- From `home-page-minimalism`: Home's Recent workouts lists the last 3 workouts with a set or a cardio row (`WorkoutLog.with_entries`). A workout with only its timer, or with exercises but no sets, is not there; it is in History ("Timer only", "Nothing logged"). Someone who started the timer and expects to find the workout on Home has to go to History.

## Exercise page

### Saving equipment while the timer is paused does not ask

- From `equipment-for-the-day`: Save equipment on a planned exercise with nothing logged adds it to the workout, but the button is not marked `data-alert-when-paused="add"`, so a paused workout timer is not asked about (Keep paused / Resume). The timer stays paused.

### Rests shift once, on the first deploy

- From `rest-timer-fixes`: the migration `MoveRestsToTheSetBefore` moves every saved rest one set earlier and drops each first set's rest. It must run once only: the development database already ran it, so `master` there shows each rest one set early until this branch is merged. Its `down` moves the rests back but cannot bring the dropped ones back. A `seed:dump` of the live database taken before the deploy would merge the old, unshifted rests back into `db/seeds/data.yml`. The live run (Heroku's release phase) is not verified.

### The rest timer in the header not seen on a real phone

- From `rest-timer-fixes`: the rest timer sits in the exercise card's header beside "Today", and Start and Stop redraw only the timer (a Turbo Stream). Checked in headless Chrome at 390 px in English only. Not seen: a real phone, Portuguese ("Descanso", "Iniciar") at 320 px, an earlier day's page, and the cardio timer in a browser (its tests pass).

### A rest of an hour or more is wider than its spot

- From `exercise-input-spacing-tags`: running, the rest timer's button is its clock. "12:34" leaves 5px beside the reps box at 390px; a rest left running past an hour reads "1:00:00" and would push into the reps box. Not tried.

### Set tags start open with the automatic Warm-up

- From `exercise-input-spacing-tags`: the tags fold under "Show tags", but when the account's automatic Warm-up ticks Warm-up on an exercise's first set the fold starts open, so a ticked tag is never hidden. With that setting on, every exercise's first set shows the tags open.

### Migrate after merging, not before

- From `optional-equipment-set-editing`: the branch's migration makes `equipment` nullable and turns bare "Free weights" and Bodyweight lifts into Not set. `master`'s code cannot read a lift with no equipment, and the worktrees share the development database, so run `bin/rails db:migrate` only once the branch is merged. The migration was only tried on a copy of the database.

### A failed attempt (0 reps) cannot be picked any more

- From `optional-equipment-set-editing`: the reps are a wheel from 1 to 99 (owner's request). A set that already has 0 keeps it as a choice, but a new set cannot be recorded with 0 reps.

### "10 kg − BW" reads as 10 minus bodyweight

- From `optional-equipment-set-editing`: an assisted set (weight taken off the body) shows as "10 kg − BW", the wording the owner chose after "10 kg + BW". Read as arithmetic it is the reverse of what it means.

### A long weight is cut in a set's Edit with BW on

- From `optional-equipment-set-editing`: at 390px wide, with "BW +" leading the field, a five-character weight such as "102.5" is slightly clipped in the Edit row; weights up to "100" fit. Under 7rem the sign drops its "BW" word (a container query). Seen in headless Chrome only.

### Wheels and edit buttons under the 44px touch size

- From `optional-equipment-set-editing`: the reps and rest wheels are 38px wide and the Edit's Cancel and Save 38px tall, below the app's 44px rule, so the row fits. Not tried with a thumb on a real phone, nor the iOS wheels themselves.

### The set table on a 320px phone and on a wide screen

- From `optional-equipment-set-editing`: under 360px the figures are a step smaller, "×" sits 10px from each figure, and Add set on an earlier day puts its rest on a second line. On a wide screen the weight column takes the spare width, so the weight sits far from the set number. Neither checked in Portuguese.

### "Add a machine" leaves the equipment form

- From `workout-page-equipment`: the link opens the Equipment page, so a type, machine or brand picked but not saved yet is lost on the way. Back returns to the form with what was saved. Chosen by the owner over typing a new machine in the form.

### A tapped menu item may stay grey on a phone

- From `workout-page-equipment`: the menu's pressed item is now rounded, but Bootstrap's grey hover and focus on a menu item are not reset for touch screens as buttons are. The menu closes on a tap, so it should not show; not verified on a real phone.

### The free weight machine not seen on a real phone

- From `workout-page-equipment`: the second free weight pick and the rounded menu were checked in headless Chrome at 390 px only.

### "Last time" needs the exercise to still exist

- From `design-audit-polish`: the exercise page's "Last time · Wed 18 Nov: …" line finds the previous session by the exercise (`exercise_id`). A plan row whose exercise was deleted from the catalogue has no exercise, so it shows no "Last time", even though older workouts with that name exist. Not seen with real data.

### Saving a set or a note can still jump to the top

- From `set-notes-removed-exercises`: the exercise page and the logged workout page keep their scroll when a set or note is saved, because Turbo morphs the page in place (`turbo_refreshes_with method: :morph, scroll: :preserve`). That only happens when the save comes back to the exact same address. An exercise page opened without `?date=` comes back with the date added, so that first save reloads the page and jumps to the top. The links in the app always add the date, so this needs a typed or old link. Likely too, not verified: a logged workout page opened with an anchor (`#entry-…`, as "Added to this workout" on a workout day's page links) may jump once on its first save, since the address differs by the anchor.

### Bodyweight sets switched back to free weights show a minus

- From `exercise-page-features`: a bodyweight lift with sets below zero (an assisted pull-up, "Bodyweight − 15.5 kg") that is switched back to free weights shows those sets as "-15.5 kg".

### A second set tag takes another tap

- From `exercise-page-features`: ticking a tag on a recorded set saves the set at once, and the page refresh closes the tag row, so a second tag needs the Tag button again.

### Drag and drop not tried on a real phone

- From `exercise-page-features`: dragging (the split page's plan, a logged workout's cards, the workout day's two cards) was only tried with emulated touch and mouse in headless Chrome. Long drags that need the screen to scroll at its edge were not fully checked.

### Moving exercises without dragging

- From `exercise-page-features`: the plan on the split page and the workout day's two cards can only be reordered or moved between cards by dragging (the ↑ ↓ arrows were removed by the owner's choice). A keyboard or screen reader cannot do it there. A logged workout keeps Move up / Move down in each card's ⋯ menu. On a workout day's page, a planned exercise leaves the workout only by dragging it back.

### The moved-row highlight does not flash twice

- From `exercise-page-features`: moving the same row twice in a row does not light it up again the second time (`.just-moved`).

### Exercise order relies on PostgreSQL

- From `exercise-page-features`: `position` is nullable and a row is numbered only once its list is reordered; new rows go last because PostgreSQL sorts NULL last. Another database would put them first.

### Rest timer edges

- From `exercise-page-features`:
  - The rest clock shows an hour digit ("0:00:42"), because it reuses the workout timer's clock.
  - The "Did you forget to stop your rest timer?" box only catches the app's own links. Swiping back, the browser's back button or closing the tab leave with the rest running; the next Add set on that exercise still asks.
  - "Save rest" (Add set while the rest runs) counts the time of the set itself as rest.
  - The minute and second lists in a set's Edit were never tried on an iPhone (where they open as the wheel). Not verified.

### A set's note and tags are one menu away

- From `audit-major-fixes`: a set is one row, and its Tag and Add note live in its ⋯ menu (owner's choice). A note or tags show under the set only once they exist, so writing the first note takes two taps more than the old always-open field. Not tried by the owner at the gym yet.

### The rest is saved without asking up to 10 minutes

- From `audit-major-fixes`: Add set while a rest runs saves the rest until that moment without the "Save rest / No rest" box when the rest started 10 minutes ago or less. The time spent setting up the next set counts as rest, and a rest someone meant to throw away is kept (it can be corrected in the set's Edit). The decision is made in the browser (`rest_alert_controller.js`, `data-rest-started`): no test runs that JavaScript; it was tried in headless Chrome only.

### Moving or saving comes back by the browser's referer

- From `audit-major-fixes`: moving or removing a logged exercise, and saving or deleting a set, return to the page they were done on through the request's referer (`redirect_back_or_to`). A browser or extension that sends no referer falls back to the old addresses, so that page jumps to the top and the back button needs one extra tap, as before. Adding a set still returns to the exercise page with `?date=` (three tests pin it), so the "jump on a page opened without the date" above still holds for Add set.

### A Cardio exercise edited from master is refused

- From `exercise-page-features` (feature 7): "Cardio" is a muscle group on this branch only. On `master`, which shares the development database, editing a Cardio exercise fails its muscle-group check until this branch is merged.

### An empty Cardio workout reads "0 sets"

- From `exercise-page-features` (features 7 and 8): a Cardio workout with an exercise but no time yet reads "0 sets" in Recent workouts and History, while the Today box says "no time yet".

### A cardio machine just added starts folded

- From `exercise-page-features` (features 7 and 8): after "Add selected", the new machine's card on the logged workout is folded like every card, so typing its first time takes one more tap (the arrow).

### The cardio timer shares the rest timer's columns

- From `cardio-timer`: a cardio exercise's timer is stored in `rest_started_at` and `rest_ended_at` of its logged exercise, the same two columns as a lift's rest. If an exercise is edited between Cardio and another muscle group while a timer is running or stopped, the page could show that time as the other kind. Not tried; it needs an admin editing the group at that moment.

### The cardio timer not tried on a real phone

- From `cardio-timer`: the timer, "Add manually" and "Stop and add" were tried in a desktop-width browser on a copy of the development database, not at 390 px and not on a phone. The "Did you forget to stop your cardio timer?" box on leaving the page, and the folded and opened cards of a Cardio workout, are covered by tests of the markup only, not seen working.

### A failed manual add folds the cardio form again

- From `cardio-timer`: on today's workout the form is folded behind "Add manually". If an add is refused (for example no time typed), the page reloads with the form folded again, and the message sits above a form to open once more.

### A cardio timer left running keeps counting

- From `cardio-timer`: a Cardio workout has no workout timer, so nothing else ends a cardio timer that was started and forgotten. It runs until Stop, Stop and add, or the throw-away ×, like a rest timer left running, and the leave-page box only asks when leaving by a link.

### Keyboard focus leaves "Add exercises" after a cancelled delete

- From `exercise-picker-delete`: an admin's × in "Add exercises" opens the confirm box as a second Bootstrap modal, which takes over the focus trap. After Cancel the pop-up stays open, but Tab can move focus to the page behind it until the pop-up is closed and opened again. Mouse and touch are not affected. Not tried with a screen reader.

### Deleting a shared exercise from the pop-up affects every user

- From `exercise-picker-delete`: the × is one tap and a confirm away while picking exercises. Deleting a shared exercise removes it from everyone's catalogue and unlinks it from their past workouts (the names stay, but those entries no longer follow later edits of the exercise). The confirm says "for everyone", but does not say who used it. One in anyone's plan is refused.

### The pop-up's delete not tried on a real phone

- From `exercise-picker-delete`: the × and the confirm box over "Add exercises" were checked in Chrome at 390 px inside a frame, not with device emulation or on a phone. Not verified: how easy the × is to hit with a thumb next to the row's checkbox, and the pop-up on the split page, a logged workout and a new workout (same partial, only the workout day's was opened).

### Editing an exercise's equipment replaces each plan's own machine

- From `exercise-equipment-chips`: saving a new equipment on Edit exercise copies it onto every one of the user's planned rows of that exercise, including a row whose machine was set on its own exercise page (the same exercise on two days with two machines ends up with one). Today's logged entry does not follow that change, while the exercise page's own Equipment row does update it.

### The equipment chips not seen signed in after the layout fix

- From `exercise-equipment-chips`: the chip line under each exercise name was checked at 390 px and 1280 px on a mock-up with the app's stylesheet, not on the signed-in split page, workout day, logged workout or exercise page, nor on a phone or in Portuguese.

## Workout page

### The one-exercise-page flow not tried on a real phone

- From `exercise-page-everywhere`: the new list rows (tap, the ⋯ menu, drag and drop) and the exercise page of an added exercise were checked in headless Chrome at 390 px (no horizontal overflow, a tap on an added row landed on its page), not on a real phone. Dragging rows by touch is not verified.

### Old Edit links of a logged exercise now give a 404

- From `exercise-page-everywhere`: `/workout_log_exercises/:id/edit` no longer exists (the exercise page replaces it), so a bookmark or an open tab on it shows "not found".

### An added exercise's page pre-fills less than a planned one's

- From `exercise-page-everywhere`: an added cardio exercise's form starts from that day's rows only, where a planned one looks back through earlier days. An added lift takes its "Last time" from earlier sessions of that exercise, the same as a planned lift.

### Logged workout rows no longer show the top set

- From `exercise-page-everywhere`: a row of a logged workout shows the exercise, its equipment and whether it has sets, not its heaviest set; the numbers are one tap away on the exercise page.

## Language

### Names typed in "Add exercises" have no Portuguese name

- From `portuguese-translation`: the quick "Create your own" form has no "Name in Portuguese" field (to keep typing low), so an exercise created there shows as typed in both languages until it is edited on the Exercises page. The same for an equipment item or tag added without one.

### Long Portuguese names are cut short in the week strip

- From `portuguese-translation`: under the week strip's circles a workout name is cut with "…": "Superiores" and "Inferiores" show as "Sup…" and "Infer…" at 390 px, where "Upper" and "Lower" fit. Seen in headless Chrome only; other long Portuguese texts (buttons, tiles) were checked on Home, a workout, a logged workout, History, Month, Account and the tags page, not on every page.

### A text added later in one language only

- From `portuguese-translation`: a new English text without its Portuguese fails `test/lib/locale_keys_test.rb` only when it is in a locale file; one typed straight into a view stays English in Portuguese. Every new text goes through `t(...)`, into both files.

### Lists sorted by their English names

- From `portuguese-translation`: the "Add exercises" groups and exercises and the tag pills are sorted by the shown name, but the Exercises page and the admin lists still follow the English names, so in Portuguese they are not quite alphabetical.

## General

### Page changes without the slide not tried on a real phone

- From `smooth-page-changes`: smooth scrolling is off and Turbo's loading bar shows after 100 ms. Both were measured in headless Chrome at phone width (with and without 300 ms of added latency), not on a phone over Wi-Fi. A load that takes just over 100 ms shows the bar for a moment, which may read as a blink. Every scroll the page makes now jumps instead of gliding: nothing in the app asked for a glide, but a later feature that wants one must pass `behavior: "smooth"` itself.

### The equipment renames not yet run on Heroku

- From `workout-page-equipment`: migration `20261201120000` renames lifts on "Cable crossover" to "Crossover", moves lifts on "Smith machine" to type Smith, and removes those catalogue items. It ran on the development database only. A user who renamed one of these items by hand keeps it, and a lift with a typed name the migration does not match keeps that name.

### The deploy-time catalogue seed not yet seen on Heroku

- From `workout-page-fixes`: the Procfile's release now runs `bin/rails db:migrate && bin/rails seed:standard`. If `seed:standard` raised on staging (for example a name clash the local test did not cover), the release would fail and the deploy would not go live. It ran cleanly twice on a fresh local database; not yet run on Heroku.

### EZ bar and W Bar are two names for one bar

- From `workout-page-fixes`: the owner chose to keep the old starter list with the new one, so free weights offer both "EZ bar" and "W Bar". Lifts may be split between the two names.

### Any user changes the shared lists for everyone

- From `everyone-manages-lists`: renaming a catalogue exercise, a piece of equipment or a set tag changes it for every user, and deleting a tag takes it off every user's sets. Nothing records who changed what. Equipment names are copied onto each lift, so a renamed or deleted item leaves older lifts with the old name.

### Rounder corners checked on two pages only

- From `home-page-minimalism`: the radii changed for the whole app (cards, modals, the confirm box and flash cards 16 → 24px; buttons, fields and menus 10 → 14px). Only the Home page and the "Add exercises" pop-up were looked at. Other pages (History's table, set rows and their ⋯ menus, the timer box, the Account page, admin pages) were not checked for content clipped at a corner or a corner that no longer matches what sits inside it.

### The back button counts addresses that differ only by from= or date= as one page

- From `design-audit-polish`: so that a save which comes back to its own page never adds a Back step, `back_trail.js` treats two addresses that differ only by `from=` or `date=` as the same page. History's day list (`/workout_logs?date=…`) and the full History list are therefore one page for Back, and so are one workout day opened for two dates in a row: Back goes past both to the page before. Only reached from Home's calendar today, so Back still goes Home; not tried with other paths.

### "Back to Home" after an edit relies on the browser's referer

- From `design-audit-polish`: a change made on a logged workout opened from Home (Save details, Add set, a cardio row, the rest timer) returns with `?from=dashboard` kept by reading the request's referer (`ApplicationController#workout_log_page`). A browser or extension that sends no referer falls back to the address without it, so that workout's Delete then returns to History, not Home (the back button still works, see above).

### Calves moved to Legs for good; master still offers Calves until merged

- From `design-audit-polish`: the migration `MoveCalvesToLegs` changed every Calves exercise in the shared development database to Legs (only "Calf raise"), and cannot be undone (which Legs exercises were Calves is not kept). Until this branch is merged, the `master` folder still lists Calves: an exercise created there as Calves fails its muscle-group check on this branch until it is edited.

### The installable app not tried on a phone

- From `design-audit-polish`: the manifest (`/manifest`), the icons (`public/icon*.png`, maskable 512) and the `apple-mobile-web-app-*` tags were checked only by loading them in headless Chrome. Adding the app to an iPhone or Android home screen, the icon's look there and the full-screen launch were not tried. There is no service worker, so the app does not open offline.

### An icon missing from the Font Awesome list shows blank

- From `design-audit-polish`: Font Awesome is built only with the icons in `$fa-used-icons` (`application.scss`). An icon added in a view or helper but not to that list renders as an empty square. `test/lib/icons_test.rb` catches the names it can read (`fa-…` literals, `icon_tag`, `icon:` and the nav icons); an icon name built another way would slip past it.

### Larger text everywhere checked only on the main pages

- From `design-audit-polish`: the base text went from 15px to 16px with one type scale. Home, the workout day, the exercise page, logged workouts, History, Month, Splits and Account were checked at 390px, 320px and 200% text with no sideways scroll; the admin pages, the forms (new/edit split, workout day, exercise), Edit timer and the sign-up pages were only seen at 390px or not at all.

### Touch and phone fixes not tried on a phone

- From `audit-major-fixes`: no tap flash, hover only with a mouse (`@media (hover: hover) and (pointer: fine)`, Bootstrap's `.btn:hover` reset under `hover: none`), the press scale, the full-screen picker's safe areas and the exercise picker's search were checked in headless Chrome with emulated touch at 390 px and 320 px, and in no real browser of the owner's (the check in WSL Chrome failed: the tab could not take screenshots). Not verified on an iPhone or Android phone: sticky hover, the home indicator over "Add selected", and the keyboard over the sticky search box.

### Muscle group and equipment pills not tried on a real phone

- From `dropdowns-off-screen`: the muscle group and equipment fields are now pills to tap instead of dropdowns. They were checked only in headless Chrome at 390 px, not on a phone. Not verified: how a tap feels, whether a pill keeps a focus ring after it is tapped on iOS, and that the 44 px pills are easy to hit with a thumb. If more muscle groups are added later, the "Add exercises" pop-up grows one row of pills for every three.

### Workout timer not tried on a real phone

- From `workout-timer`: the timer box, its live clock and paused counter, the paused-timer alert and Edit timer were checked only in headless Chrome at 390 px and 1280 px, not on a phone. Not verified: the clock after the phone sleeps for a long time, the press and pop-up motion on a device, and the alert reopening "Add exercises" after Resume in a private window (it uses sessionStorage; if blocked, the list does not reopen, but the timer still resumes).

### Opening today's workout logs it when the automatic timer is on

- From `workout-timer`: with "Start the workout timer automatically" on, opening today's workout (even just to look at it) logs it with no exercises and starts its timer. It stays in History, as an empty workout, until it is deleted.

### A forgotten timer keeps counting

- From `workout-timer`: a timer left running or paused keeps counting until it is stopped, even days later; History then shows a very long workout until it is corrected with Edit timer. Edit timer changes only the finish (not the start or the pauses) and refuses a finish that leaves less time than the paused total.

### Times to the minute beside a length to the second

- From `workout-timer`: the start and end on a time line show hours and minutes, while the length is to the second, so "11:09 PM ~ 11:50 PM" can sit next to "30 min 10 s" and not add up at a glance.

### The paused-timer alert only covers the app's own links

- From `workout-timer`: leaving the workout with the browser's back button, a swipe back or by closing the tab does not ask about a paused timer; only the app's links (the back arrow, the menu, Plan) do.

### Bottom bar not tried on a real phone

- From `bottom-navbar-mobile`: the bottom tab bar, the back arrow in the top bar's corner and the iPhone safe-area padding (`viewport-fit=cover`) were checked only in desktop Chrome inside a 390 px frame. Not verified: that the tabs clear the iPhone home indicator, that a phone turned sideways keeps the page clear of the notch, the tap feel, and the fixed back arrow while Safari's toolbar slides. A flash card can also cover the back arrow for up to 5 seconds.

### Exercises page pages a big muscle group

- From `exercise-page-features`: the Exercises page folds by muscle group but still pages 30 exercises, so a big group can continue on page 2.

### Exercise page features not tried on a real phone

- From `exercise-page-features`: everything on this branch (equipment pills, tags, notes, folds, ⋯ menus, drag and drop, the rest timer, cardio rows and the Cardio button) was checked in headless Chrome at 390 px only, never on a real phone.

### Tab bar speed fixes not tried on a phone

- From `bottom-nav-speed`: the tab lighting on tap, the single page swap and Back were checked in headless Chrome at 390 px with an 800 ms delay added, never on an iPhone or Android phone. Most of what is left of the wait is the trip from the phone to the server (Heroku waking up, or the WSL forwarding to the dev server), which this branch does not change.

### A link waits on the old page instead of showing a saved copy

- From `bottom-nav-speed`: Turbo no longer shows its saved copy of a page you visited before while the fresh one loads (`no-preview`, for every link, not just the tabs). On a slow connection the old page stays on screen until the new one arrives, with only the lit tab (for a tab) and Turbo's loading bar after 500 ms. The browser's Back still shows its saved copy at once.

### The saved copy for Back relies on the tab being put back

- From `bottom-nav-speed`: the tapped tab is lit before Turbo saves the old page for Back, so `bottom_nav.js` puts the server's tab back on `turbo:before-cache`. If a later Turbo version saved the page at another moment, Back could show the wrong tab lit until the page is reloaded. Checked with turbo-rails 2.0.23 only.

## Split page

### A tapped day not tried on a real phone

- From `weekday-dropdown-fix`: "New workout day" opened from a day circle has no weekday dropdown and names the day under its title. Checked in Chrome inside a 390 px frame (the window would not resize), in English and Portuguese, not on a phone. The day is sent as a hidden field: if two tabs add a workout on the same day, the second gets the dropdown back with an error, which was tested but not seen in a browser.

# Issues resolved (DONE)

## Exercise page

### Exercises
  - When editing an exercise the equipment settings should be added globally. But when editing the equipment setting from a previously or current exercise (doc/Features/Pics/WhatsApp Image 2026-12-02 at 10.29.56 AM.jpeg and doc/Features/Pics/WhatsApp Image 2026-12-02 at 10.29.57 AM.jpeg) it should only be added for that logged or logging exercise. If unsure please ask
- Fixed on `equipment-for-the-day` (owner, 2026-12-08: "I want to only change the equipment globally only when I chaneg on the split pages but for during the workout day I want to only change for the day"):
  - Edit exercise (the pencil) is the one global change: the exercise and the user's own plans with it, never logged workouts (`ExercisesController#follow_equipment_on_own_plans`, unchanged). The split page has no equipment editor of its own (owner: Edit exercise only).
  - A planned exercise's page (from a workout day) now saves the equipment on that day's logged exercise only (`WorkoutExercisesController#update` through `WorkoutExercise#entry_on!`); the plan keeps its own, so next week starts from the plan again. With nothing logged yet the save logs the workout with that exercise (owner: "Save it, log workout"); a refused save logs nothing.
  - The exercise page and the workout day's row show that day's equipment; a day still to come has no Equipment card.
  - An exercise added while training already saved on its own entry only (`WorkoutLogExercisesController#update`).
  - The two screenshots show the equipment form from before 2026-12-02 (Bodyweight pill, "Free weight" dropdown), since replaced.

### Timer
  - The rest timer currently reloads the whole page, which when adding the weight reloads it and resets the input. I want the start timer and stop timer for rest to no do that.
  - Location and where currently is being recorded is off putting (next to weight and sets). I want the timer to sit on next to the Today, past workouts no need to have a timer. And when saving the workout the time should be recorded on the previously set workout. Do these changes to the existing data as well.
  - With the open space from the timer please move the Reps and Weight input to the left.
- Fixed on `rest-timer-fixes` (doc: `doc/rest-timer-fixes.md`):
  - Start and Stop answer with a Turbo Stream that redraws only the timer (and, on Stop, the set that took the rest), so what is typed in Add set stays.
  - The timer sits in the exercise card's header beside "Today". Stop saves the rest on the set just done (owner: "Yes"); Add set while a rest runs ends it on the set before. Add set has no rest field on an earlier day; a past set's rest is corrected in its Edit.
  - A migration moved every existing rest one set earlier and dropped each first set's rest (owner: "If there is a rest time set on the first set remove it"); `db/seeds/data.yml` got the same shift.
  - Weight × Reps starts at the left.

### The rest timer beside Reps not seen on a real phone

- From `exercise-input-spacing-tags`: the rest timer is placed at the right end of Weight × Reps by a container query (`.add-set`, 20rem and wider). It was checked in headless Chrome only. An iPhone older than iOS 16 has no container queries and would always show the old row above the fields; phones under about 384px wide (iPhone SE, mini) show that row by design. Not verified on a real phone, nor on the logged workout page in a browser.
- No longer applies on `rest-timer-fixes`: the timer left Weight × Reps for the card header, and the container query is gone.

### Exercise page

- Edit exercise (the pencil) has no machine or equipment: only the name, the Portuguese name, the muscle group and Unilateral. The equipment fields are shown only when an exercise is created (`exercises/_form.html.erb`, `if exercise.new_record?`), since an exercise's equipment is only what its lifts start with. Today a lift's machine is changed on its own exercise page (the Equipment row) or from a logged card's ⋯ → Edit. To decide: should saving it there change only new lifts, or also the lifts already on the plans (for a shared exercise, other users' plans too)?
- Fixed on `exercise-equipment-chips`:
  - Edit exercise shows the equipment fields. Saving a change also changes the user's own plans with that exercise (owner: "Also my plans"); logged workouts and other users' plans keep theirs.
  - A lift's equipment is a rounded chip (type, machine, brand) on the split page's plan rows, a workout day, a logged workout and the exercise page, on its own line under the name with the muscle group.

## Workout page

### Workout page

- Machine and type of machine has double info of the same thing. Make Type of Machine be Plate loaded, Pin loaded, Smith, Cable and those categories. Now for machine it should be Hack Squat, leg extensions, Curl, Bench, Squat Rack. Also for Free weight the option for machine should be visible, Because for example I can squat in sqaute rack with free weights as barbabell. If you are unsure ask me. For Freewight limit it to Bench and Squat Rack, for now
- Highlight when pressing edit or delete is square which looks weird since everything is rounded, make the highlight round as well - /home/pedro_hosonode/personal-projects/fitness_app/doc/Features/Pics/WhatsApp Image 2026-12-01 at 1.55.37 PM.jpeg
- Fixed on `workout-page-equipment`:
  - Free weights take a second pick, the machine they are used on: Bench or Squat rack ("Barbell · Squat rack"), a catalogue kind of its own ("Machines for free weights") offered only with free weights.
  - Types of machine are Plate loaded, Pin loaded, Smith and Cable. "Smith machine" left the machines, "Cable crossover" is "Crossover", Preacher curl was added; the other machines stay (owner: double info is fine under the exercise name). A migration moves the lifts and catalogue rows that had the old names.
  - "Add a machine" under the machine pills opens the Equipment page on Machines.
  - Every menu's pressed item is a rounded pill inset from the menu's edge.

- Create button is white, which does not stadn out to as a button.
- If a workout timer is running when I go back to the Home page when nothing is recorded yet it says star workout even though I started it, CHnage it to if timer running has the go back to workout
- Add selected is stading out too much, have the create button onn its place if no exercise has been selected. If there are exercises selected then change it to add selected.
- I can not see tags on Mobile why? Investigate why and add it back.
- Also where is the plate loaded, pin loaded and dumbbells kettlebell options?
- Have the unilateral option when adding a set as well. I missed adding it when adding a exercise and now I want the option when adding a set.
- ALso need to be able the exercises I add, I can not change if it is unilateral or not
- Fixed on `workout-page-fixes`:
  - Create is a blue button at the foot of "Add exercises", and becomes Add selected only while an exercise is ticked.
  - Home says Continue once today's workout is logged (its timer started or an exercise added).
  - The standard catalogue (`db/seeds/standard.rb`: Warm-up, Superset, 1 Partial, 2 Partials, Assisted, Drop set; Dumbbell, Kettlebell, Barbell, Straight Bar, W Bar, EZ bar, Weight plate; Plate loaded, Pin loaded, Cable; the machines and the 18 starter exercises) is created on every Heroku deploy by `bin/rails seed:standard`.
  - An exercise's Unilateral is changed from the workout (pencil on every workout row and on the exercise page, "Edit exercise" in a logged workout card's ⋯ menu, each returning there) and shows as a pill.

### Workout

- When adding the weight for an exercise form the plan it opens the page for the exercise but when adding/editing the exercise that I add on topof the exercises already set for the workout it send the user to the workout page with the retractable exercise logs. Images: 
  - doc/Features/Pics/Screenshot 2026-12-08 142939.png
  - doc/Features/Pics/Screenshot 2026-12-08 142944.png
  - doc/Features/Pics/Screenshot 2026-12-08 142949.png
- I want whether is a exercises added or already set for the day to open the exercise page the same page as when opening a already set exercise. I don't want the retractable pages anymore, 1 page per exercise so it is easier to maintain. The workout page should be a list of the exercises and then each exercise we can edit and add weight.
- Fixed on `exercise-page-everywhere`:
  - An exercise added while training has its own exercise page (`/workout_log_exercises/:id`), the same template as a planned one's, so a workout day's row, a logged workout's row and Home's Today box all open the same page. The separate Edit page is gone.
  - Saving a set, a note or the equipment, the rest timer and the cardio rows come back to that page.
  - A logged workout's page is a plain list of its exercises (no folding cards); each row opens its exercise page.

## Language

### No Brazilian Portuguese

- The owner (2026-12-01): "No brazillian portuguse translatalion. Translate evertyhing to Brazillian portuguese and add a option on the account page to be able to change the language". Asked whether typed names (Push, Chest, Dumbbell, Warm-up, exercise names) are translated too: "Translate everything".
- Fixed on `portuguese-translation`: the Account page's Preferences card has English / Português (Brasil) pills (`users.locale`), and every page, message, email, date, number and confirm box follows them. Saved names stay English in the database and are shown in Portuguese: the fixed lists (workouts, muscle groups, kinds of equipment) from `names.pt-BR.yml`, and exercises, equipment and tags from their own "Name in Portuguese" (`name_pt`), which the starter catalogue and the development data already have.

## Workout day

### Weekday dropdown after tapping a day

- When adding a new workout day when creating a split I tap the day and the form the next page has a day of the week dropdown section, remove that since I already clicked on teh day I want to add it. If there is a button to just add worout without clicking on the day then ahve the dropdwon form.

- Fixed on `weekday-dropdown-fix`. Cause: "New workout day" always drew the "Day of the week" select, even when the empty circle tapped on the week had already chosen it (`?weekday=`). Now `WorkoutDaysController#new` keeps that the day was tapped (`@weekday_tapped`), the form sends the day hidden (plus a `weekday` marker), and the page names it under the title ("Monday", in Portuguese "Quarta-feira"). If saving fails for another reason (no workout chosen) the day stays hidden; if the tapped day was taken meanwhile, the dropdown comes back to pick another. The Today box's "Add workout day" (no day tapped) and Edit workout day still show the dropdown.

### Long exercise names on a workout day

- From `exercise-page-features`: next to the "3 sets" chip and the buttons, a long name ("Seated Lateral Raise") wraps to three lines on a 390 px phone.
- Fixed on `audit-major-fixes`: the row's boxed chevron button is gone (the whole row is the link, with a plain chevron), and the sets chip sits under the name, so the name takes the row's width; a 74-character name wraps on whole words at 390 px.

## Dropdowns

### Dropdowns past visible screen

- The dropdowns only go down which is an issue when the dropdown is at the end of the bottom of the page. for example here - /home/pedro_hosonode/personal-projects/fitness_app/doc/Features/Pics/Screenshot 2026-11-19 133850.png. I want the dropdowns to go up if the field they are showing go beyond past visible screen. This issue is only on Mobile with browser testing no actual Mobile device
- Fixed on `dropdowns-off-screen`. Cause: the fields were native `<select>`s, whose option list the browser draws itself; a page cannot make it open upward. On a real phone it opens the system picker, but desktop Chrome's device mode draws its desktop list, which ran past the screen. The muscle group (the "Add exercises" modal and the exercise form) and the equipment (the exercise page and the logged exercise's edit page) are now pills to tap (`shared/_choices`), with no list to open. The workout and weekday selects on the workout day form, at the top of the page, and the user menu, which already flips up, are unchanged.

## Exercises

### Equipment looked mandatory

- The equipment setting for the exercise has to be optional. As in a plus thing. So give me some ideas that can make that form look more optional then mandatory. The current UI seems mandatory by having free weights as a standard setting with Not Set as the standard options. I was thinking to have 1 more option as Not Set together with Free Weights, Machine and remove Bodyweight as it should be a weight option not equipment. Then adding not set to the Equipment form we can remove not set as a option from the dropdown of Free Weights and Machine. If unsure please ask
- Fixed on `optional-equipment-set-editing`: "Not set" is the first equipment pill and the default (`equipment` NULL, no chip); the sub-lists have no "Not set" of their own; the machine brand is optional; the section reads "Equipment (optional)" and is folded on the exercise forms. Bodyweight left the equipment: it is a BW switch beside each set's weight, with "BW +" or "BW −" in the field (`workout_sets.bodyweight`). Bare "Free weights" lifts became Not set (the migration). The same branch reworked the set row and its Edit. See [doc/optional-equipment-set-editing.md](../optional-equipment-set-editing.md).

### Only an admin managed the catalogue, the equipment and the set tags

- The owner, while reviewing the Workout page issues (2026-12-01): "isnt it because it is for ADMIN only? I want for regular users to also add tags and change the plate loaded stuff. Basically i want admin to be able to delete catalogue workouts and thats it nothing else the rest all the users should be able to do it". The Users page stays admin-only (owner's answer).
- Fixed on `everyone-manages-lists`: every user adds, renames and deletes equipment and set tags (Account and the user menu link them for everyone), adds exercises to the shared catalogue (the New exercise page, or "Add to the shared catalogue" in "Add exercises") and edits the catalogue's exercises, from the Exercises page or the pencil on a workout day. Only an admin deletes a catalogue exercise (the ⋯ Delete and the × in "Add exercises"). No user or admin flag was changed in the data.
- Picking tags and equipment was already open to every user, so this does not explain the open Workout page issues about tags not showing on a phone and the missing Plate loaded, Pin loaded, Dumbbell and Kettlebell options. Those stay open.

### No notes per set

- on the workout_exercises page, each set has no note text field only when you edit it. I want the text field to always be present to add a quick note and have it saved when the text is added
- Fixed on `set-notes-removed-exercises`: every set has its note field under it, always visible. Leaving the field or pressing Enter saves it. The pen now only edits weight and reps.

### Deleted exercise shows up in workout page

- I added and delete one exercise as a test and the exercise appaeared under "From this day, not in this workout" why? When I delete an exercise I want it to be removed that's all
- Fixed on `set-notes-removed-exercises`. Cause: the workout day page was both the workout and the plan, and its "Add exercise" put the exercise on the day's plan (`WorkoutExercisesController#create`), so Triceps pushdown became a planned Lower exercise and was offered under "From this day, not in this workout". Now the split page is the plan (each workout day's card plans its exercises), and "Add exercise" on a workout day's page adds to that day's workout only. Removing an exercise from a workout keeps it on the plan if it was planned; one added while training is gone. Triceps pushdown is still on Lower's plan in the existing data: remove it with the × on the split page.

### Future workout logs have present days logged

- I just added a exercise on a future workout and the logs showed it as added on the day added but not the day it was supposed to happend. For example: added curl to Friday but it is Wednesday, and the logs saved it as added November 18th (Wednesday). Now here is the issue, I want to be able to add to the past wprkput as well since I might forget to add a exercise but remember the next day. Also if I workout between 11pm and 1am the workout will be split into 2 days which is not really ideal. So I need help to brainstorm a solution, specially the future logs. For the past midnight I thought about adding a small tags or ntoe saying it the exercise was logged past midnight, day after the first logs, so it stays in the day started but shows the time you worked out which it is the next day. What you think could be a solutioni for these issues. - /home/pedro_hosonode/personal-projects/fitness_app/doc/Features/Pics/Screenshot 2026-11-19 134940.png
- Fixed on `workout-logs-date` (first bullet): a workout day's pages log sets on the date that workout falls on this week, so Wednesday's workout opened on Thursday fills in Wednesday, and a workout later in the week shows its day with no Add set form (the server refuses it too). "Start workout" and "Train as extra" log today. The pages carry their date, so a session started before midnight stays on its day. The Lower workout of 19 Nov was moved to 18 Nov. The note-field bullet of the same heading stays open under Issues. See [doc/workout-logs-date.md](../workout-logs-date.md).

## General

### Bottom NAV bar
- It feels slow and snappy. Since Bottom Nav bart should be just routing investigate why is it slow. Since it is routing it should be quick and no snap between pages being changed.
- Fixed on `bottom-nav-speed`: the server answered tab pages in 30–80 ms, so the wait was on the phone. A tapped tab now lights at once instead of when the page arrives (`app/javascript/bottom_nav.js`), and a tab change draws the page once, with no old saved copy first (`turbo-cache-control: no-preview` in the layout). See [doc/bottom-nav-speed.md](../bottom-nav-speed.md).
- Still jumpy and about 0.5 s per tap (owner, 2026-12-03). Fixed on `smooth-page-changes`: Bootstrap's smooth scrolling (on by default) made every page change slide for about 250 ms after it was drawn, as Turbo scrolled the new page to the top (and Back to its saved place); it is off (`$enable-smooth-scroll: false` in `config/_bootstrap_variables.scss`), so the page lands in one frame. Turbo's loading bar now shows after 100 ms instead of 500 (`app/javascript/application.js`), so a tap shows it was taken while the page is on its way. The server answers in 20–80 ms; the rest is the phone's round trip.

### Alerts

- Alerts do not look appropriate to the UI of the app, please change it to match the style of the app and make it disappear after coupld of seconds, like 5 seconds is fine
- Fixed on `alerts-and-back-button`: a white card at the top of the screen that fades in and out in 0.5 s and leaves after 5 s; delete confirmations are an in-app box over a tinted page instead of the browser pop-up. See [doc/alerts-and-back-button.md](../alerts-and-back-button.md).

### Back button

- Back button does not work the way I intended, I want the back button to always go back to the page the user was in before. For example I clicked on the workout circle inside the Active split box on home page but the back button goes to the split page. The back button should go back to the previously visited page. Since this will mostly be a Mobile App and those apps do not have browser back buttons that will be useful.
- Fixed on `alerts-and-back-button`: the back button is a round arrow that returns to the page visited before, skipping form pages and deleted records, and falls back to the parent page when the tab has no earlier page. See [doc/alerts-and-back-button.md](../alerts-and-back-button.md).

## Home page

### Only Split workout are selectable on rest day

- I want to be able to either add the split day or create a new one.

### Days on the split names and repetitive workout names

- Since the workout is static and only Admin can edit, I believe, change the way it is now to only display the workout name wihtout the date and incase it is the same as on one of the say, for example: I do Lower on Tuesday and there is Lower on Wednesday and Saturday. Have a option to move either one, like a info pop up. Make this possible for all splits.

### Deleting workout

- Issue happends when deleting workout coming from home page. When I click on the workout and it opens I then delete it I get redirected to the logged exercises page. Please make sure I go back to the home page.

### No add workout on rest day button

- No button to start a workout on Rest days. If I go to the gym to do something I want to be able to add it. And when it is recorded make sure it shows it was a rest day but I when to the gym. Also it does not change the split but adds a info saying this day I did this.

### Back to the plan left a trained workout on the calendar

- When I remove the workout move from Saturday to Sunday it stayed on the calendar. If I remove the workout from the week on the Today page it should update everywhere. (owner, 2026-11-23)
- Cause: "Back to the plan" deleted every move of the week, including Lower's move to Sunday after Lower had been trained on Sunday. "This week" then put Lower back on Saturday, while the calendar still showed the workout logged on Sunday. Moving a workout already refused once it was logged that week; going back to the plan did not.
- Fixed on `back-to-plan-keeps-trained`: "Back to the plan" undoes only the moves of workouts not trained yet this week, and keeps the one a trained workout swapped with. It says which stayed ("Lower stays on Sunday: a trained workout keeps its day"), and it is hidden when nothing can go back (`Split#undoable_week_moves`). The logged workout is never touched.

### Split override

- Currently because I logged 2 workouts for the day I can only see the previously set on. Please delete the old one from the db also check if it is still possible to log workouts on the same day. It should only be possible if the split changes.

### Calendar and week showed a missed day as done

- Currently on calendar the workout days appeared to be missed (white color on calendar) and week appears to be done (filled with blue), but yesterday I missed the workoutday and still is colored as if I did the workout - Check /home/pedro/code/pqdesu/fitness_app/doc/Features/Pics/Screenshot 2026-11-21 074724.png and /home/pedro/code/pqdesu/fitness_app/doc/Features/Pics/Screenshot 2026-11-21 074728.png. I want on calendat to be filled wtih blue if a workout was logged and white like it is now if the workout has no logs. ON the week do the same. Also have a different way to show whihc day of the week it is by having a circle around the day.
- Cause: on the calendar the only filled circle was today, and a logged day was a white ring; on the week strip every planned day was filled whether or not it was trained. A workout left with nothing in it (Friday 20: an Upper log with no exercise) counted as logged.
- Fixed on `calendar-month-and-missed-days` (owner's rules, 2026-11-24, same on the calendar and the week strip): a day of the plan (with that week's moves) is filled blue from today on, or once trained; a planned day that passed with nothing logged is dotted (a link to add the workout late); a workout on a day the plan did not have is a light ring; today has a ring around it. "Logged" is an exercise added or the timer started, so a workout with nothing in it is not logged. Every day has a tooltip and a halo when pointed at.

### Calendar and week

- Small UI issue on calendar. The numbers appeared to be slight off center. Check /home/pedro/code/pqdesu/fitness_app/doc/Features/Pics/Screenshot 2026-11-21 080640.png
- Cause: each day's number was a 21px line of text (the inherited line height of 1.5) in a 44px circle, so the line started half a pixel down and the browser rounded the number 1px low (measured on the screenshot: 1px low, half a pixel right).
- Fixed on `calendar-number-centring`: `.calendar-day` has `line-height: 1`, so the line starts on a whole pixel and the digits' centre is 21.9px in the 44px circle. See [doc/calendar-number-centring.md](../calendar-number-centring.md).

### Deleting a workout opened from Today goes to the dashboard

- From `bottom-navbar-mobile`: the Today page's box shares its links with the dashboard's, and they carry `?from=dashboard`. Opening a logged workout from Today and deleting it returns to the dashboard (`/dashboard`), not to Today. Its back arrow follows the pages visited, so it still returns to Today.

- Fixed on `today-dashboard-consolidation`: Today and the dashboard are one Home page at `/`, so deleting a workout opened from it returns there (`/dashboard` now redirects to `/`).

### A week move without a Referer lands on Today

- From `bottom-navbar-mobile`: "Move a workout" and "Back to the plan" return to the page they were sent from by its Referer. A browser that sends none (a strict privacy setting) lands on Today even when the move was made on the dashboard. The move is still saved. Not verified on such a browser.

- Fixed on `today-dashboard-consolidation`: there is one Home page now, so landing on it is landing where the move was made.

## Exercise page

### The Cardio tile of the week comes and goes

- From `exercise-page-features` (feature 7): the week overview's Cardio tile shows only in a week with cardio, and sits alone on a second row under the four others, so the box is taller that week.
- Fixed on `home-page-minimalism`: the Home page no longer has the week overview (its tiles and day list are gone; the Month page keeps its own tiles).

### Exercise name edit

- I can not edit the name of the exercise after adding it. Make it possible on this page: [screenshot](../Features/Pics/screenshot-2026-11-16-221022.png). Only Admins

### Muscle group typed when editing an exercise

- When editing the name of the exercise I can also edit the muscle group by typing which should not be the case it should be via dropdown

## History page

### Table columns off-screen on a phone

- At phone width (390 px) the History table (`/workout_logs`) is wider than the screen (about 595 px in a 364 px box). It scrolls sideways inside its own box, so the Exercises and Sets columns start off-screen and only Date, Workout and part of Split show until you swipe the table. Found in the phone-width browser check on 2026-11-17.
- Fixed on `history-table-mobile-columns`: on a phone each workout is one cell (date, then workout with its Rest day and split chips, then "9 exercises · 27 sets") next to the Open button, so the table fits the screen; from tablet width up the six columns show as before. See [doc/history-table-mobile-columns.md](../history-table-mobile-columns.md).
