# Fitness app: full project context

Written 2026-11-16, from `master` at `466ce00` (after pull request 6, `split-page-fixes`). Updated the same day on the branch `known-gaps-fixes`, which fixes the "Known gaps" this file used to list; sections 2, 3, 5, 6 and 8 describe the app as it is on that branch.

This file is a handoff prompt. Paste it into a new Claude Code session, or ask Claude to read it, to continue the project on another machine or user with everything that was decided so far. Nothing in it depends on earlier conversations.

---

## 1. What you are picking up

You are continuing work on a personal workout tracker built with Ruby on Rails, in the repository `pqdesu/fitness_app`. The owner is its only developer and its first user. They describe the core use as:

> I go to the gym, log my workouts and what I did for the day, and then that's it.

The original brief, in the owner's words:

> Make a simple, UI friendly and easy to use Fitness app that helps you keep track of your workouts.
> The app needs to be very intuitive, easy to use and user friendly.
> It will be a simple POST and GET request app. The user will record their exercises (of his choice by typing the name) and the amount of sets and weight used for the lift. It can also choose which brand of machine or if it is free weights.

Use the brief to judge every design choice: prefer the simplest, most obvious screen and flow, with few taps and little typing on a phone at the gym. Do not add features that were not asked for.

---

## 2. Product decisions already made

Do not reopen these unless the owner brings them up.

1. **Keep the planning layer.** Splits, workout days and planned exercises stay. The owner was offered a logging-only version and chose to keep the planning.
2. **Keep the shared exercise catalogue and the admin role.** Users can select an exercise from the catalogue, or create their own. Every user can add to the catalogue and edit its entries; only an admin can delete them (owner, 2026-12-01, replacing "only an admin can add, edit or delete").
3. **A user-created exercise is saved as that user's own exercise.** Only they see it, and it appears in the picker next to the catalogue.
4. **Equipment is per lift, and optional.** Not set (the default), free weights, or a machine, whose brand the user may type as free text (owner, 2026-12-02). Bodyweight is a BW mark on each set's weight, not an equipment.
5. **A split is shown as a week,** Sunday to Saturday, one circle per weekday with its initial letter, coloured when that weekday has a workout day and blank when it does not.
6. **The plan is only which exercises, and it is made on the split page.** There are no target sets, reps or weights in the plan. The split page sets the workouts on the week and the exercises of each; nothing else changes the plan.
7. **Sets are added by opening an exercise.** Each set has a weight and reps, shown in that order (weight first). "Add set" adds the next one. A recorded set can be corrected in place or deleted.
8. **Exercises are added through a modal** that shows the catalogue grouped by muscle group (Chest, Back, Shoulders, Biceps, Triceps, Legs, Calves, Core), including the user's own exercises, with the option to create a new one on the spot.
9. **A workout day's name comes from a fixed list:** Push, Pull, Legs, Lower, Upper, Anterior, Posterior, Full Body. Legs and Lower count as the same workout. This keeps a workout comparable over time, across splits.
10. **Logged workouts belong to the user, not to the split.** Deleting a split or a day keeps the history.
11. **One split is the active split.** The dashboard follows it. If the user has not chosen one, the oldest split is used.
12. **Every sub-page has one back button to its parent page,** not to the browser's previous page. Top-level pages (Dashboard, Splits, History, Exercises) have none.
13. **Splits have their own page.** The dashboard shows the month calendar, this week, today's workout from the active split, and last time's session of that workout with the heaviest set per exercise.
14. **An admin is a normal user with extras.** The owner's words: "Admin can create catalogue exercises but it can also create private exercises. Only difference of the admin is to create catalogue exercises and other admin stuff like delete user, manage stuff etc". An exercise anyone creates is private unless they tick "Add to the shared catalogue" (ticked by default on the catalogue's own "New exercise" page, unticked in the modal). On 2026-12-01 the owner narrowed the admin's extras: "admin to be able to delete catalogue workouts and that's it… the rest all the users should be able to do it". So the admin deletes catalogue exercises and manages users; every user adds to and edits the catalogue, the equipment and the set tags.
15. **Weights keep three decimals,** for example 1.111 kg.
16. **One logged workout per workout per day.** Sets added from two splits on the same date go into the same log, and the same exercise into the same entry. (Decided while fixing the known gaps; the owner asked for the gap to be fixed, not for this exact rule.)
17. **An exercise is on a day once and in a logged workout once.** Typing the name of an exercise the user can already pick uses that exercise.
18. **Training never changes the plan.** An exercise added on a workout day's page goes into that day's workout only. Removing an exercise from a workout keeps it on the plan if it was planned; if it was not planned, it is gone. (Owner, 2026-11-20: "When adding exercises on the workout day it should not add it to the plan".)
19. **The workout timer.** A workout records when it started and ended. Pressing "Start timer" logs the workout if it is not logged yet. With the automatic timer on (Account settings), opening today's workout starts it and its timer, with no exercise yet. It has Start, then Pause and Resume, and Stop, which ends it for good (a timer paused and never stopped ends at its pause). The time between each Pause and Resume adds up as paused time, left out of the recorded time. Only the start, the pause, the stop and the paused total are saved; the page counts the time in between. Only today's workout starts; once started it pauses, resumes and stops on any day, past midnight too. While paused the paused time counts up on screen, and Resume adds it to the paused total. Recorded and paused times are exact to the second, never rounded ("Do not round it"). While the timer is paused, adding an exercise or a set asks whether to keep it paused or resume it, and leaving the workout page whether to keep it paused or stop it, so a paused timer is not forgotten (owner, 2026-11-21). A timer left running is corrected from History, where a pen beside its time opens "Edit timer" to set the finish in hours and minutes, seconds at 0 (owner, 2026-11-21), and the workout keeps its own date, with each time's date shown as a badge (11:30 PM [20/11] ~ 1:00 AM [21/11] · 1 h 20 min · paused 10 min). (Owner, 2026-11-20: "Instead of stopped, make it paused and resume", then "Also keep the stop button".) (Owner, 2026-11-20: "The workout can start the moment I open it without a exercise".)

---

## 3. How the owner wants you to work

- **Work on a branch, in the project folder.** On 2026-12-22 the owner said "I will not work with worktrees anymore", replacing the rule of 2026-11-16. Create a branch named for the work from `master` (`git switch -c <branch> master`) before the first edit, and never edit or commit on `master`. The folder is shared with the owner: if it has uncommitted changes you did not make, or another branch is checked out, ask before switching.
- **The owner tests before merging.** Do not finalize a branch unprompted. A server started from the project folder shows the branch that is checked out, so leave the work's branch checked out and say which one it is.
- **Look at UI changes in a browser.** The first real browser check (on `known-gaps-fixes`, headless Chromium at phone and desktop widths) found that the in-place set editing was unusable on a phone, which no test had shown.
- **Finalizing uses the `finalize-branch` skill** (`.claude/skills/finalize-branch/SKILL.md`). When the owner says to finalize, finish or wrap up the branch: run the tests, write `doc/<branch>.md`, commit, push, open a pull request.
- **Never merge or pull for the owner.** Do not merge a pull request, enable auto-merge, or run `git pull` or `git merge`. Give the commands instead. In their words: "I will also do the git pull myself I want to be in control of what comes and goes."
- **Branch names** are two to five plain lowercase words joined by dashes, with no digits, dates or `claude/` prefix, for example `split-page-fixes`.
- **Change docs are very detailed.** The owner asked for "every step, decision, files changed, reason behind, how it is working now. Everything". The nine-section layout is in the skill.
- **Issues live in `doc/Issues/Issues.md`,** with screenshots in `doc/Issues/Pics/`. The owner writes issues there and asks for a section to be fixed. Move fixed issues under "Issues Resolved".
- **Prompt files live in `doc/Prompt/`.** `fitness-app-prompt.md` is an older prompt; where it differs from this file (for example it says a typed exercise name is not saved), this file is the current one.
- **Say plainly what was not verified.** Before `known-gaps-fixes`, UI work was checked by tests and HTTP requests only.
- **Ruby and PostgreSQL run natively.** Ruby 3.3.13 (through rbenv) and PostgreSQL are installed on the owner's machine, so run `bin/rails test`, the server and migrations directly. Do not use Docker for them.

---

## 4. Stack and setup

- Ruby 3.3.13, Rails 8.1, PostgreSQL
- Devise for accounts
- Bootstrap 5.3 with SCSS (dartsass-sprockets), Font Awesome, simple_form
- Hotwire: Turbo and Stimulus through importmap (no Node build)
- Minitest; one integration test file carries most of the coverage

Setting up a fresh clone:

```bash
git clone git@github.com:pqdesu/fitness_app.git
cd fitness_app
bin/setup
bin/rails db:seed
bin/rails server
```

PostgreSQL must be running locally; the databases are `fitness_app_development` and `fitness_app_test`. The seed creates an admin account for development (`admin@example.com` / `admin123456`, overridable with `ADMIN_EMAIL` and `ADMIN_PASSWORD`, which production requires) and a starter catalogue of 14 exercises. It never makes an existing account an admin: if that email already has an account that is not one, it stops and changes nothing.

The development database does not travel with the repository. On a new machine the splits, days and logged workouts are gone: sign up or sign in as the admin, create a split, then run the mock task for last week's data.

```bash
bin/rails test
bin/rails mock:last_week                 # logs last week's sessions for every split
bin/rails mock:last_week EMAIL=me@x.com  # one user only
bin/rails mock:clear                     # deletes the workouts the mock task logged
```

`gh` must be signed in (`gh auth status`) for the finalize skill to open pull requests.

---

## 5. Data model

```
User (Devise; admin flag; active_split_id; time_zone)
 ├─ Split (name)
 │    └─ WorkoutDay (day: one of the fixed workout names; weekday 0..6, unique per split)
 │         └─ WorkoutExercise (exercise_id, name, equipment, machine_brand)
 ├─ WorkoutLog (date, workout name, notes; workout_day_id optional)
 │    └─ WorkoutLogExercise (exercise_id, workout_exercise_id optional, name, equipment, machine_brand, notes)
 │         └─ WorkoutSet (set_number, reps_completed, weight_used, notes)
 └─ Exercise (name, muscle_group; user_id nil = shared catalogue, set = that user's own)
```

Rules worth knowing:

- `Lift` (`app/models/concerns/lift.rb`) is included by `WorkoutExercise` and `WorkoutLogExercise`. The linked exercise decides the name, and the name is also stored on the row so history survives the exercise being deleted. `machine_brand` is required when equipment is `machine` and cleared otherwise.
- Renaming an `Exercise` renames its planned and logged rows. An exercise that is part of someone's plan cannot be deleted.
- A `WorkoutLog` copies its user and workout name from the workout day when created. `WorkoutLog.of_workout("Lower")` finds Legs and Lower sessions from any split.
- A `WorkoutLogExercise` started from the plan copies the plan's exercise and equipment. `top_set` is the heaviest set, with reps as the tie-break.
- A `WorkoutSet` numbers itself as the next set. Reps can be zero (a failed attempt). Weight is optional (bodyweight) and is a `decimal(8, 3)`. A set marked `bodyweight` (its BW button) has its weight added to or taken off the body, so it may be negative and is never a top weight.
- `User#current_split` is the active split, or the oldest split when none is chosen.
- A user has one `WorkoutLog` per workout per date (Legs and Lower together). `WorkoutExercise#entry_on!(date)` finds or creates that log and the exercise's entry in it; every set added from an exercise page goes through it.
- A `WorkoutLogExercise` may link to a planned exercise of the log's own day, or of the same workout in another of the user's splits.
- An exercise is unique per workout day and per logged workout (checked when adding). An `Exercise` name is unique in the catalogue and among one user's own, ignoring case.

---

## 6. Pages and flows

Navbar: Dashboard, Splits, History, Exercises.

- **Dashboard (`/`, `pages#home`).** Signed out: landing page. Signed in: month calendar with this week's row and today marked and each day with a logged workout ringed and linked to it, this week from the active split with today ringed, today's workout, "last time" (the most recent earlier session of the same workout, heaviest set per exercise), recent logs, and counts of splits, workouts logged and sets recorded.
- **Splits (`/splits`).** List of splits as week strips; the active one is ringed and badged. "Set as active" sends `PATCH /splits/:id/activate`.
- **Split page (the plan).** The week of circles: a coloured day scrolls to its card below, a blank day adds one (choose the workout from the fixed list and the weekday). Under it, one card per workout day with its weekday, a pen (workout and weekday), a trash (delete the day), its planned exercises each with a × to take it off the plan, and "Plan exercises", which opens the catalogue modal for that day.
- **Workout day page (the workout).** Opened from the dashboard ("Start workout", "Train as extra", the week). It lists the day's planned exercises, then the ones added to this workout ("Added to this workout", with a × to take them out). "Add exercise" opens the catalogue modal and adds to that date's workout, starting it if needed; the plan is not changed. A workout later this week shows no "Add exercise". "Plan" goes to the day's card on the split page. A row shows "N sets" once sets were recorded on that date.
- **Exercise page (`workout_exercises#show`).** "Today" lists the sets as Set, Weight, Reps. Each row has a pen to edit weight and reps in place (Stimulus `row_edit_controller.js`, Save, Cancel, Esc) and a trash to delete. Under each set is its note field, always shown; leaving it or pressing Enter saves the note. The form below adds the next set, pre-filled from the last one. Adding the first set creates today's `WorkoutLog` for that workout, dated in the user's time zone. Equipment for the lift is set here, and today's entry follows a change.
- **History (`/workout_logs`).** Logged workouts, newest first, 20 per page. A log page shows its exercises and sets, lets the user add exercises (planned or from the catalogue), edit the date and notes, and delete. The pen on a logged exercise edits its equipment and a note.
- **Exercises (`/exercises`).** The catalogue plus the user's own exercises, 30 per page. Everyone adds to and edits the shared ones and manages their own; only an admin deletes a shared one.
- **Users (`/admin/users`, admin only, in the user menu).** Every account, with "Make admin" / "Remove admin" and "Delete". An admin's own row has no actions, so one admin always remains.

Conventions in the code:

- A sub-page view starts with `<% back_to "Label", some_path %>` (helper in `application_helper.rb`); the layout draws the button.
- `ExercisePicker` (`app/controllers/concerns/exercise_picker.rb`) reads what the "Add exercises" modal sends.
- Shared partials: `shared/_exercise_picker`, `shared/_equipment_fields`, `splits/_week`, `pages/_calendar`, `workout_sets/_set`.
- Styles are in `app/assets/stylesheets/components/` (shared by pages) and `pages/` (one page), listed in order in `application.scss`.
- `Paginated` (`app/controllers/concerns/paginated.rb`) and `shared/_pagination` page the long lists.
- `ApplicationController` requires sign-in everywhere and runs each request in the browser's time zone, read from a cookie set by `app/javascript/time_zone.js`. The zone is also saved in `users.time_zone` and used when a browser has not reported one yet.
- Every lookup is scoped to the signed-in user's own records.

---

## 7. History of the work

Each merged branch has a detailed doc in `doc/`. Read the relevant one before changing that area.

| Order | Branch | What it did | Doc |
|---|---|---|---|
| 1 | `first-ui` | Code review fixes, the first UI, the admin user | `doc/first-ui-changes.md` |
| 2 | `catalogue-or-typed-exercises-and-equipment` | User-created exercises, equipment per lift, split planned as a week, plan reduced to exercises only | `doc/catalogue-or-typed-exercises-and-equipment.md` |
| 3 | `claude/universal-back-button-4813cc` | Back button on every sub-page | `doc/universal-back-button.md` |
| 4 | `dashboard-calendar-and-active-split` | Active split, new dashboard, logs that outlive splits, browser time zone | `doc/dashboard-calendar-and-active-split.md` |
| 5 | `split-page-fixes` | Program-only day page, quick remove, weight before reps, set editing, mock data task | `doc/split-page-fixes.md` |
| 6 | `known-gaps-fixes` | One workout per day, no duplicate exercises, admin private exercises and users page, three-decimal weights, notes, pagination, saved time zone, Rubocop | `doc/known-gaps-fixes.md` |
| 7 | `calendar-logged-days` | Calendar highlights only days with a logged workout, and each opens what was recorded | `doc/calendar-logged-days.md` |

State on 2026-11-16: on the branch `calendar-logged-days`, `bin/rails test` passes with 48 runs, 563 assertions, 0 failures, and `bundle exec rubocop` reports no offenses.

---

## 8. What is open

### Open issues (from `doc/Issues/Issues.md`)

None. The two Calendar issues are fixed on the branch `calendar-logged-days`: a calendar day is highlighted only when a workout was logged on it, and it is then a link to that workout (or, with several workouts on the day, to `/workout_logs?date=YYYY-MM-DD`, which lists them).

### Known gaps

The gaps this section listed until 2026-11-16 are fixed on the branch `known-gaps-fixes`. What is left:

- **Time zone, first visit ever.** The zone is now saved on the user, so a new session starts in it. Only a user's very first page still renders in UTC and reloads once, and a user whose browser has never run the script stays in UTC.
- **Data from before the new rules is not merged.** Two logs of the same workout on one date, or an exercise doubled on a day or in a log, stay as they are; the rules apply to what is added from now on. With two logs of a workout on one date, new sets go to the older one. Mock workouts logged by the old task can be removed with `mock:clear` and logged again.
- **`mock:clear` only removes plans added by the new task.** Planned exercises the old task added to empty days carry no mark and stay.
- **Deleting the last set of the day leaves an empty logged workout** (it shows as "0 sets" in History until deleted).
- **Notes are added by editing.** A set's note is typed after pressing its pen, and a logged exercise's note on its edit page; the "Add set" form has no note field, to keep it to two fields.
- **History and the users table scroll sideways on a phone** when the columns do not fit.
- **Rubocop's config was relaxed to the code's existing style** (symbol arrays as `[:a, :b]`, `end` aligned with the variable, no method or block length limits) instead of rewriting the code.
- **Admin screen is users only:** make or unmake an admin, delete a user. Nothing else is managed there.

---

## 9. Where to start

1. Read `CLAUDE.md`, then this file.
2. Check the current branch and `git status`, and create a branch for the work (section 3).
3. Read `doc/Issues/Issues.md` for what the owner wants next. Work on what is listed under "Issues" there; if nothing is, ask.
4. Run `bin/rails test` before and after changes.
