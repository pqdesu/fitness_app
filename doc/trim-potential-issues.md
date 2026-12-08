# trim-potential-issues

## 1. Summary

Docs only. The "Potential issues" section of `doc/Issues/Issues.md` went from 64 items to 24. Every item left was checked against the current code on `master` (db1354f) and is still a real risk. The rest were removed for one of four reasons:

- only a "not checked on a real phone / headless Chrome" note, which the owner no longer needs;
- already fixed in the code;
- out of date (the branch is merged, or the deploy already ran);
- working as the owner decided, with no defect.

No code, test or config changed. `bin/rails test`: 230 runs, 0 failures.

The branch was first called `mark-phone-checks` (its first request) and renamed before it was pushed.

## 2. Timeline

1. **"Check Issues.md and mark all the potential issues about not being checked on a real phone and only checked on headless chrome."** 27 headings got a `[Phone]` prefix, and a line under the section's intro explained it.
2. **"Remove all the issues about headless chrome since I have been deploying it on my phone and using it so any issues I will point it out."** 20 sections that were only a phone check were removed. 7 sections that mixed a phone note with a real risk were kept, with the phone sentences taken out. The `[Phone]` prefix and its line were removed, and so was the empty "Split page" group.
3. **"Check the current code and the potential issue to investigate if they really are an issue? if not remove please. Use the impeccable skill for an audit of those potential issues."** Each of the 64 remaining items was traced in the code (models, controllers, views, SCSS, Stimulus controllers, migrations, `heroku releases`). 40 were removed and 24 kept. Some kept items were reworded where part of them had been fixed or had moved.
4. **"Pick which to fix"**: the owner picked all 16 offered fixes (to be done one branch each, after this one).
5. **"Finalize it first"**: this doc, the commit, the push and the pull request.

## 3. Starting point

The section had collected notes from every branch since mid-November. Many said only "checked in headless Chrome at 390 px, not on a real phone". Others described a state that had since changed:
- branches not merged yet;
- migrations not yet run on Heroku;
- layouts that were replaced later.

Others again recorded the owner's own choices as risks. The real risks were hard to find among them.

## 4. Changes

All changes are in `doc/Issues/Issues.md`, "Potential issues" section only. "Issues resolved" and the open issues are untouched.

### Removed: only a phone or headless-Chrome check (20, step 2)

These sections said nothing more than "not tried on a real phone":
- Month arrows
- Calendar numbers on an iPhone
- Home page seen only on a rest day
- Calendar hover and missed-day links
- The new Home page on a rest day
- Rest timer in the header
- Tapped menu item staying grey
- Free weight machine
- Drag and drop
- Cardio timer
- The pop-up's delete
- Equipment chips not seen signed in
- The one-exercise-page flow
- Touch and phone fixes
- Muscle group and equipment pills
- Workout timer
- Bottom bar
- Exercise page features
- Tab bar speed fixes
- A tapped day on the split page

### Removed: already fixed in the code (step 3)

| Item | Why it is gone |
|---|---|
| Bodyweight sets switched back to free weights show a minus | Bodyweight is per set now (`workout_sets.bodyweight`). `make_equipment_optional` marked the old bodyweight sets, and the weight field shows `weight&.abs`, so a set saved with BW off is positive. |
| A rest of an hour or more is wider than its spot | The rest timer moved to the card header beside "Today" (`rest-timer-fixes`); it no longer sits beside the reps box. |
| A cardio machine just added starts folded | A logged workout's exercises are a plain list now (`exercise-page-everywhere`), with no folding cards. |
| Saving a set or a note can still jump to the top | The `#entry-…` anchor links are gone. The rest needs a typed link without `?date=`, which the app never makes. |
| The set table on a 320px phone and on a wide screen | Add set has no rest field any more, so there is no rest on a second line. The rest of the note was description, not a defect. |
| Rest timer edges: the hour digit ("0:00:42") | The rest clock is `m:ss` (`short_clock`, `format: "short"`). |

### Removed: out of date (step 3)

| Item | Why it is gone |
|---|---|
| Migrate after merging, not before | `optional-equipment-set-editing` is merged. |
| A Cardio exercise edited from master is refused | `exercise-page-features` is merged. |
| Calves moved to Legs; master still offers Calves | `design-audit-polish` is merged. |
| Rests shift once, on the first deploy | Heroku release v10 (2026-12-08) deployed 81ec971, the merge of `rest-timer-fixes`, so `MoveRestsToTheSetBefore` ran in the release phase. `db/seeds/data.yml` was updated on that branch too. |
| The equipment renames not yet run on Heroku | Migration `20261201120000` has been deployed since v7/v8. |
| The deploy-time catalogue seed not yet seen on Heroku | `release: bin/rails db:migrate && bin/rails seed:standard` has run in every release since v5, and all of them went live. |
| Editing an exercise's equipment replaces each plan's own machine | Since `equipment-for-the-day` (owner, 2026-12-08), the plan's equipment changes only through Edit exercise. A plan row cannot get its own machine from the exercise page any more, and a day's equipment is that day's only by rule. |

### Removed: working as the owner decided (step 3)

Each of these is a choice the owner made, most of them recorded in `CLAUDE.md`:
- A very heavy top weight (over 10,000 kg) shown smaller: never reached by real weights, and the Home page has no tiles now.
- Folded boxes close after a move: Home has no "This week" or folding Recent rows now, so only the calendar fold could close.
- "Last time" no longer says where it came from.
- Recent workouts leaves out a workout with nothing logged (`CLAUDE.md`: "Home's Recent workouts leave it out").
- Set tags start open with the automatic Warm-up (owner, 2026-12-02).
- 0 reps cannot be picked (owner's request).
- "10 kg − BW" wording (owner's wording).
- "Add a machine" leaves the equipment form (owner's choice).
- Exercise order relies on PostgreSQL (the app runs on PostgreSQL).
- Rest timer edges: "Save rest" counts the set's own time (that is how the rest is defined).
- A set's note and tags are one menu away (owner's choice).
- The rest is saved without asking up to 10 minutes (owner, 2026-11-26).
- Deleting a shared exercise from the pop-up affects every user (admin only, by rule).
- Old Edit links of a logged exercise give a 404 (no link in the app points there).
- Logged workout rows no longer show the top set (owner, 2026-12-08).
- A text added later in one language only: a working rule, guarded by `locale_keys_test.rb` and `raise_on_missing_translations`.
- Page changes no longer slide (asked for).
- EZ bar and W Bar (the owner kept both).
- Any user changes the shared lists (owner, 2026-12-01). Its one real side effect is kept as its own item, below.
- Rounder corners and larger text checked on some pages only: verification notes, no defect.
- The back button treats `from=` and `date=` addresses as one page (owner, 2026-11-27).
- The installed app does not open offline (no service worker, by design).
- An icon missing from the Font Awesome list (guarded by `icons_test.rb`).
- Opening today's workout logs it with the automatic timer on (owner, 2026-11-20).
- A forgotten timer keeps counting (Edit timer exists for this).
- Times to the minute beside a length to the second (owner's format).
- A link waits on the old page (`no-preview` was asked for).
- The saved copy for Back relies on the tab being put back (speculative, about a future Turbo version).
- A long weight is cut in a set's Edit with BW on: seen in headless Chrome only, before the edit row was redone.

### Kept and reworded (24)

Each was confirmed in the code. Where part of an item was fixed, only the live part was kept, and the file each one sits in is now named.

- **Home page:**
  - Missed days follow today's plan.
  - **An empty workout blocks "Move a workout"** (was "A workout with nothing in it still shows in some places"). Recent workouts and "Last time" now use `with_entries`; `movable_days` and `week_move_error` still count every log.
  - The desktop calendar's fold button.
- **Exercise page:**
  - Saving equipment while paused.
  - **The reps wheel and the edit buttons under 44px** (the rest wheel is gone).
  - "Last time" needs the exercise.
  - A second set tag takes another tap (noting that the Edit row allows several).
  - Moving without dragging.
  - The moved-row highlight (cause named: the morph keeps `.just-moved`).
  - **Leaving with a rest running only asks on the app's links** (was "Rest timer edges").
  - Referer on move/save (its reference to a removed item dropped).
  - **Empty Cardio "0 sets"** (History only now).
  - Cardio timer shares columns ("an admin" became "any user").
  - Failed manual add refolds.
  - Cardio timer left running.
  - Keyboard focus after a cancelled delete.
- **Workout page:** an added cardio exercise pre-fills less (title narrowed to cardio).
- **Language:**
  - Names typed in "Add exercises".
  - Long Portuguese names in the week strip.
  - Lists sorted by English names.
- **General:**
  - **A renamed piece of equipment leaves older lifts with the old name** (from the shared-lists item).
  - "Back to Home" relies on the referer.
  - The paused-timer alert only covers app links.
  - Exercises page pages a big group.

## 5. Decisions

- **The test for "not really an issue"**: fixed, out of date, or the owner's recorded choice with no defect. Removed items are listed above, so any can be restored.
- **Mixed items were reworded, not dropped** (for example the empty-workout item). The alternative, removing the whole item because part of it was fixed, would have lost a real risk.
- **The headless-Chrome layout note about a long weight with BW on was removed.** The owner asked to drop headless-only findings, and the edit row has been redone since it was seen. Assumption: if it still clips, the owner will report it.
- **Heroku state was read with `heroku releases -a fitnessapp`** (read only), and nothing was run on Heroku. Assumption: a release listed as a "Deploy" passed its release phase, since a failed release command does not go live.
- **The full scored impeccable audit (detector, theming, performance) was not run.** The request was to verify these items, so the audit's accessibility and touch checks were used to rank the kept ones, with no score.
- **The branch was renamed** from `mark-phone-checks` to `trim-potential-issues`, since its final content is the trim. It had not been pushed.

## 6. How it works now

`doc/Issues/Issues.md` → "Potential issues" holds 24 items under Home page, Exercise page, Workout page, Language and General. Each says which branch it comes from and where the code is. The owner picked 16 of them to fix next, one branch each:
- move without dragging
- focus after a cancelled delete
- the desktop calendar's "collapsed"
- the 38px wheel and buttons
- save equipment while paused
- back/swipe skipping the alerts
- failed cardio add refolding
- the cardio timer's columns
- empty workout blocking Move
- missed days in old weeks
- equipment rename not reaching lifts
- "Last time" after a delete
- second tag
- moved row lighting once
- empty Cardio "0 sets"
- Exercises page paging

## 7. Tests and verification

- `bin/rails test`: 230 runs, 2950 assertions, 0 failures, 0 errors, 0 skips.
- Each kept item was traced in the code by reading the files named in it. Nothing was tried in a browser or on a phone, so the layout items (the 38px sizes, the Portuguese week strip) rest on the CSS only.
- The Heroku claims rest on `heroku releases`; the database there was not queried.

## 8. Every file changed (2)

- `doc/Issues/Issues.md`: "Potential issues" trimmed from 64 to 24 items, and the kept ones reworded where needed.
- `doc/trim-potential-issues.md`: this document.

## 9. Known gaps

- None of the 24 kept issues is fixed here; 16 are queued as separate branches.
- Four of the queued fixes need a decision from the owner first: back/swipe alerts (the browser's own box or nothing), missed days in old weeks (record past active splits?), equipment rename (rename past logs too?), and Exercises page paging (by group, or no paging).
- No new potential issues were added: the branch changes no code.
