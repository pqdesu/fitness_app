# Issues

# Potential issues

Risks a branch knowingly left behind: not seen as a bug yet, but they could become one. Each says which branch it comes from. When one is seen for real it moves up to the open issues; when it is fixed it moves to "Issues resolved".

## Home page

### Moving or saving comes back by the browser's referer

- From `audit-major-fixes`: moving or removing a logged exercise, and saving or deleting a set, return to the page they were done on through the request's referer (`redirect_back_or_to`). A browser or extension that sends no referer falls back to the old addresses, so that page jumps to the top and the back button needs one extra tap.

### A cardio timer left running keeps counting

- From `cardio-timer`: a Cardio workout has no workout timer, so nothing else ends a cardio timer that was started and forgotten. It runs until Stop, Stop and add, or the throw-away ×, like a rest timer left running, and the leave-page box only asks when leaving by a link.

### The confirm box restarts a pop-up's focus trap through Bootstrap's private field

- From `picker-focus-after-cancel`: `confirm_dialog.js` switches off the focus trap of a pop-up under the confirm box ("Add exercises") and back on after it through `Modal#_focustrap`, which is not Bootstrap's public API (checked with Bootstrap 5.3.8). If an upgrade renames it, the trap is no longer restarted: while the box is open the focus sits in the pop-up behind it (Escape closes the pop-up instead of the box), and after Cancel Tab can reach the page. Nothing else breaks.

### An added cardio exercise's page pre-fills less than a planned one's

- From `exercise-page-everywhere`: an added cardio exercise's form starts from that day's rows only (`WorkoutLogExercisesController#show`), where a planned one looks back through earlier days (`WorkoutExercisesController`). An added lift takes its "Last time" from earlier sessions of that exercise, the same as a planned lift.

### Two workouts trained on one rest day: Home shows only the first

- From `rest-day-continue-button`: on a rest day the Today box shows the first workout trained anyway (logged, not Cardio, by id), and its Continue leads to it. A second one trained that day (say from another split) is not in the box; it is reached from the week strip, which then opens History's list of the day, or from History.

### The Rest day chip under the Today box's title not seen on a phone

- From `rest-day-continue-button`: a workout trained anyway shows a "Rest day" chip under its title in the Today box. It was checked in Chrome at desktop width only; at phone width (390 px) it was not seen, so its spacing there is not verified.

## Exercise page

### A re-created exercise doesn't find its old "Last time"

- From `last-time-by-name`: an exercise deleted and created again with the same name starts with no "Last time". Its old logged entries lost their exercise on the delete, and a lift linked to the new exercise matches by `exercise_id` only (`WorkoutLogExercise.previous_for`), so they are not found. Only lifts with no exercise at all match by name. Not seen in use.

### The weight in a set's Edit is too narrow below 360px with BW on

- From `set-edit-touch-size`: on a phone under 360px wide, a set's Edit with the BW switch on leaves the weight number about 7px of room (the "+" or "−" sign takes the rest of the box), so "16" does not show while editing. It was already too narrow before (about 11px on `master`); the wider reps column took 4px more. Phones 360px and wider are not affected. Seen in Chrome at 320px, not on a real phone.

## Language

### Names typed in "Add exercises" have no Portuguese name

- From `portuguese-translation`: the quick "Create your own" form has no "Name in Portuguese" field (to keep typing low), so an exercise created there shows as typed in both languages until it is edited on the Exercises page. The same for an equipment item or tag added without one.

### Long Portuguese names are cut short in the week strip

- From `portuguese-translation`: under the week strip's circles a workout name is cut with "…": "Superiores" and "Inferiores" show as "Sup…" and "Infer…" at 390 px, where "Upper" and "Lower" fit.

### Lists sorted by their English names

- From `portuguese-translation`: the "Add exercises" groups and exercises and the tag pills are sorted by the shown name, but the Exercises page and the Equipment and Tags pages still follow the English names (`order(:name)`), so in Portuguese they are not quite alphabetical.

## General

### The Exercises page loads the whole catalogue

- From `exercises-page-groups`: the Exercises page is no longer paged (owner, 2026-12-12), so it loads every exercise the user can see, and their plan counts, in one request. Fine for today's catalogue (47); a catalogue of many hundreds would make the page slow to load. Not measured.

### A Cardio workout shows "Deleted" as its split in History

- From `empty-cardio-counts`: History's Split column (and the phone line) shows "Deleted" for a Cardio workout, because a Cardio workout has no split workout behind it (`workout_day_id` is empty) and the view reads that as a deleted split. Seen on the dev data in Chrome; it is how `master` shows it too.

### Nothing records who changed a shared list

- From `everyone-manages-lists` (split from "A renamed piece of equipment leaves older lifts with the old name", whose rename half `equipment-rename-lifts` fixed): every user adds, renames and deletes the shared equipment, set tags and catalogue exercises, and nothing records who changed what. A rename of shared equipment now also renames every user's exercises and plans that use it.

### "Back to Home" after an edit relies on the browser's referer

- From `design-audit-polish`: a change made on a logged workout opened from Home (Save details, Add set, a cardio row, the rest timer) returns with `?from=dashboard` kept by reading the request's referer (`ApplicationController#workout_log_page`). A browser or extension that sends no referer falls back to the address without it, so that workout's Delete then returns to History, not Home (the back button still works).

### The plan's history only knows what the model callbacks saw

- From `missed-days-history`: `plan_versions` is written by callbacks on `User` (active split), `Split` (made, deleted) and `WorkoutDay` (made, deleted, weekday changed). A plan changed without them (`update_all`, `delete_all`, raw SQL, a console fix) is not recorded, and the calendar then judges the past days after it by the plan before. The history also starts on the day the migration ran: earlier weeks are still judged by the plan of that day, and moves deleted before it by a weekday change cannot come back.

### Moving an exercise out of Cardio drops a timed cardio time

- From `cardio-timer-kind`: changing an exercise's group out of Cardio drops the cardio timer of every logged exercise of it that has no cardio row yet, running or stopped, for every user (a shared exercise is edited by anyone). The minutes timed are lost and have to be typed in by hand if the exercise is moved back. Moving a lift into Cardio saves a running rest on its last set instead, so nothing is lost there.

### Back's alerts depend on how Turbo handles Back

- From `leave-page-alerts`: `back_guard.js` holds Back by adding its popstate listener before Turbo's (it is the first import in `application.js`), and after "leave" it hands the move to Turbo again as a popstate with the same state, which Turbo (turbo-rails 2.0.23) reads with `location`. If a Turbo upgrade adds its listener earlier, reads history some other way, or the import order changes, Back stops asking (as before this branch) or, on "leave", the page might not change. Check Back from a paused workout after a Turbo upgrade.

### An empty workout filled again later can make two workouts of one split on a day

- From `empty-workout-move`: a workout left empty no longer holds its day, so another workout of the same split can be moved onto that day and trained there. The empty one still exists (History lists it as "Nothing logged"), and its own page can still add exercises to it. If the user does that, the split has two logged workouts on one day, which the one-workout-per-split-per-day rule (`WorkoutLog#only_workout_of_its_split_that_day`) only checks when a workout is created or its date changes. Not seen in use; found by reading the code.

# Issues resolved (DONE)

## Exercise page

### The cardio timer shares the rest timer's columns

- From `cardio-timer`: a cardio exercise's timer is stored in `rest_started_at` and `rest_ended_at` of its logged exercise, the same two columns as a lift's rest. If an exercise is edited between Cardio and another muscle group while a timer is running or stopped, the page could show that time as the other kind. Any user can edit an exercise's muscle group.
- Fixed on `cardio-timer-kind`: changing an exercise's group into or out of Cardio closes the open timer of each of its logged exercises as what it was (`Exercise#close_open_timers`): a running rest goes onto its last set, as Stop would (`WorkoutLogExercise#end_rest!`), and a cardio time is dropped (it has no row to go to). A logged exercise that already has cardio rows stays cardio, so its timer is kept. No new columns. See [doc/cardio-timer-kind.md](../cardio-timer-kind.md).

### Leaving with a rest running only asks on the app's links

- From `exercise-page-features`: the "Did you forget to stop your rest timer?" box (`rest_alert_controller.js`) listens to clicks and form submits only. Swiping back, the browser's back button or closing the tab leave with the rest running.
- Fixed on `leave-page-alerts` (owner, 2026-12-09: catch Back in the app): Back inside the app (the browser's Back, Android's back button, a swipe back) now opens the same box. `back_guard.js` adds a popstate listener before Turbo's and holds the move while the box asks: Stop timer saves the rest and goes back, Stay here or closing the box keeps the page. Closing the tab or reloading still does not ask (the owner's choice), nor does Back to a page that was a full page load rather than a Turbo visit. See [doc/leave-page-alerts.md](../leave-page-alerts.md).

### The paused-timer alert only covers the app's own links

- From `workout-timer`: leaving the workout with the browser's back button, a swipe back or by closing the tab does not ask about a paused timer; only the app's links (the back arrow, the menu, Plan) do (`timer_alert_controller.js` listens to clicks and submits only).
- Fixed on `leave-page-alerts`: Back from a workout's page while its timer is paused asks Keep paused / Stop timer through `back_guard.js`, like the app's links. Back onto one of that workout's own exercises does not ask. Closing the tab or reloading still does not ask. See [doc/leave-page-alerts.md](../leave-page-alerts.md).

### A failed manual add folds the cardio form again

- From `cardio-timer`: on today's workout the form is folded behind "Add manually" (`cardio_entries/_form`). If an add is refused (for example no time typed), `CardioEntriesController#create` redirects and the form is folded again, so the message sits above a form to open once more.
- Fixed on `cardio-form-stays-open`: both refusals of `CardioEntriesController#create` pass a one-request `flash[:cardio_open]`, so the page comes back with the form open under the "Not added" message and "Add manually" saying it is open (`aria-expanded`). Opening the page again later starts folded, as before. "Add manually" also has an id of its own, so the page's morph refresh keeps that button and Bootstrap's collapse keeps updating it (without it, after a refresh the button's open/closed state stopped following the form, also on `master`). The typed incline and speed are not kept: the form pre-fills from the last row, as before. See [doc/cardio-form-stays-open.md](../cardio-form-stays-open.md).

### Saving equipment while the timer is paused does not ask

- From `equipment-for-the-day`: Save equipment on a planned exercise with nothing logged adds it to the workout, but the button (`workout_exercises/show`) is not marked `data-alert-when-paused="add"`, so a paused workout timer is not asked about (Keep paused / Resume). The timer stays paused.
- Fixed on `equipment-paused-alert`: the exercise page's equipment form carries `data-alert-when-paused="add"` when saving it adds the exercise to the workout (a planned exercise with nothing logged that day), so a paused timer asks Keep paused / Resume first, like Add set. An exercise already in the workout saves its equipment without asking, since nothing is added. See [doc/equipment-paused-alert.md](../equipment-paused-alert.md).

### The reps wheel and the edit buttons under the 44px touch size

- From `optional-equipment-set-editing`: the reps wheel in a set's Edit is 38px wide (`.wheel-select`, 2.375rem) and the Edit's Cancel and Save about 38px tall (`.set-edit-actions .btn`), below the app's 44px rule, so the row fits.
- Fixed on `set-edit-touch-size`: on a touch screen (`pointer: coarse`) the wheel is 44px wide (2.75rem, in Edit and Add set) and Cancel and Save are 46px tall, like every other button there; a desktop keeps them thinner, as the owner chose on 2026-12-02. Below 360px the reps column grows from 2.75rem to 3rem so the wheel fits, and the gap beside the weight's title closes up (.25rem) so "Weight" stays inside the card. See [doc/set-edit-touch-size.md](../set-edit-touch-size.md).

### Keyboard focus leaves "Add exercises" after a cancelled delete

- From `exercise-picker-delete`: an admin's × in "Add exercises" opens the confirm box as a second Bootstrap modal, which takes over the focus trap (`confirm_dialog.js` gives it back to nothing). After Cancel the pop-up stays open, but Tab can move focus to the page behind it until the pop-up is closed and opened again. Mouse and touch are not affected.

## Workout page
- Fixed on `picker-focus-after-cancel`: the cause was wider. Bootstrap's focus traps share one set of listeners on the page, so opening the confirm box over "Add exercises" left the pop-up's trap listening while the box took the focus: the focus was pulled back behind the box (Escape closed "Add exercises" and left the box open), and after it closed nothing restarted the pop-up's trap. `confirm_dialog.js` now switches the pop-up's trap off before the box opens and on again after it closes, and puts the focus back on what opened the box (the × pressed, or the ⋯ of a menu item that has closed). See [doc/picker-focus-after-cancel.md](../picker-focus-after-cancel.md).
### Moving exercises without dragging

- From `exercise-page-features`: the plan on the split page and the workout day's two cards can only be reordered or moved between cards by dragging (the ↑ ↓ arrows were removed by the owner's choice). A keyboard or screen reader cannot do it there. A logged workout keeps Move up / Move down in each row's ⋯ menu. On a workout day's page, a planned exercise leaves the workout only by dragging it back.
- Fixed on `move-without-dragging`: every drag has buttons for the keyboard and screen readers, hidden until Tab reaches them so the rows look the same to a finger (owner's choice, 2026-12-08). The split page has Move up / Move down; a workout day's "In this workout" has Move up / Move down and, on a planned row, Take out of the workout (asking first when it has sets); "Still to do" has Add to the workout. The page comes back with the focus on that row's buttons (`ActionsMenuHelper#row_moves`, `row_moves.js`). See [doc/move-without-dragging.md](../move-without-dragging.md).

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

### Exercises page pages a big muscle group

- From `exercise-page-features`: the Exercises page folds by muscle group but still pages 30 exercises (`ExercisesController#index`), so a big group can continue on page 2.
- Fixed on `exercises-page-groups` (owner, 2026-12-12: stop paging): `ExercisesController#index` loads the whole catalogue the user can see, without `Paginated`, and the page has no page links, so every muscle group is whole and its count chip right. History and the users page still page. See [doc/exercises-page-groups.md](../exercises-page-groups.md).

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

### A renamed piece of equipment leaves older lifts with the old name

- From `everyone-manages-lists`: equipment names are copied onto each lift, and renaming or deleting an item on the Equipment page (`Admin::EquipmentItemsController#update`) does not touch them, so older lifts keep the old name. Nothing records who changed a shared list.
- Fixed on `equipment-rename-lifts` (owner, 2026-12-09: exercises and plans only): renaming an item renames it on every exercise and split plan that has it, for every user (`EquipmentItem#rename_on_lifts`, matched within the item's kind: free weights and machines in `equipment_name` under that equipment, machine types in `machine_type`, machines for free weights in `free_weight_machine`). Logged workouts keep the name they were trained with, and a deleted item's name stays on lifts, as before. "Nothing records who changed a shared list" is not fixed and stays under Potential issues. See [doc/equipment-rename-lifts.md](../equipment-rename-lifts.md).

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

### An empty Cardio workout reads "0 sets"

- From `exercise-page-features` (features 7 and 8): a Cardio workout with an exercise but no time yet reads "1 exercise · 0 sets" in History (`summary_counts`), while the Today box says "no time yet".
- Fixed on `empty-cardio-counts`: History (`workout_logs/index`) uses the Today box's rule, a Cardio workout with no cardio time, and reads "1 exercise · no time yet" on a phone and "no time yet" in the wide Sets column (`workout_logs.index.no_time_yet`, "sem tempo ainda" in Portuguese). `summary_counts` is only used on a split workout day's page, so it is unchanged. See [doc/empty-cardio-counts.md](../empty-cardio-counts.md).

### The moved-row highlight does not flash twice

- From `exercise-page-features`: moving the same row twice in a row does not light it up again the second time: the page morphs and the row already carries `.just-moved`, so its animation does not restart.
- Fixed on `moved-row-highlight`: after each morph refresh, `row_moves.js` takes `.just-moved` off the moved row and puts it back after a reflow, which starts the highlight over, so it lights up on every move. JS only; checked in Chrome on the split page and a workout day's "In this workout". See [doc/moved-row-highlight.md](../moved-row-highlight.md).

### A second set tag takes another tap

- From `exercise-page-features`: ticking a tag from a set's ⋯ menu (Tag) saves the set at once, and the page refresh closes the tag row, so a second tag needs the Tag button again. In the set's Edit the ticks wait for Save, so several can be ticked there.
- Fixed on `tag-row-stays-open`: a tick from the tag row sends `tags_open` (`row_edit_controller.js#save`, only for a tag pill), `WorkoutSetsController#update` turns it into `flash[:tags_open]` (the set's id), and `workout_sets/_set` draws that set's row open with Tag and "+ Tags" at `aria-expanded=true`. Both toggles have ids so the morph keeps them. The Edit's Save and the note come back closed, as before. See [doc/tag-row-stays-open.md](../tag-row-stays-open.md).

### "Last time" needs the exercise to still exist

- From `design-audit-polish`: the exercise page's "Last time · Wed 18 Nov: …" line finds the previous session by the exercise (`WorkoutLogExercise.previous_for`, by `exercise_id`). A plan row whose exercise was deleted from the catalogue has no exercise, so it shows no "Last time", even though older workouts with that name exist.
- Fixed on `last-time-by-name`: `previous_for` takes the lift's name (`name:`) and matches by it when the lift has no exercise, from both exercise pages (`WorkoutExercisesController#show`, `WorkoutLogExercisesController#show`). A plan row has none only when loaded from seed data (an exercise on a plan cannot be deleted); a logged exercise has none once its exercise is deleted. Lifts with an exercise still match by it. See [doc/last-time-by-name.md](../last-time-by-name.md).

### Missed days follow today's plan, even in old weeks

- From `calendar-month-and-missed-days`: a day is "planned" or "missed" by the active split's plan with that week's moves (`DayStates#planned_on?` asks the active split's `week_plan`). A week trained under an earlier split, or before a weekday was changed, is judged by today's plan, so it can show a missed (dotted) day that was never planned then, or an off-plan ring on a day that was.
- Fixed on `missed-days-history` (owner, 2026-12-09: keep a full plan history): a new `plan_versions` table records, from each date, which split and weekdays were the user's plan (`PlanVersion.record!`, called by callbacks on `User`, `Split` and `WorkoutDay`). `DayStates` judges a day before today by the plan of that date (`PlanVersion#week_plan`, with that week's moves), and today and later by the plan now. Changing a weekday now clears only the moves of this week and later, so a past week keeps its own. See [doc/missed-days-history.md](../missed-days-history.md).

### An empty workout blocks "Move a workout"

- From `calendar-month-and-missed-days`: the calendar, the totals, Recent workouts and "Last time" now ignore a workout with nothing logged, but "Move a workout" does not: `Dashboard#movable_days` and `Split#week_move_error` count every log of the week, so a workout opened and left empty cannot be moved and is refused as "already trained".
- Fixed on `empty-workout-move`: the move rules count only workouts logged as the calendar sees them (`WorkoutLog#logged?`: an exercise in it or the timer started; in SQL the new `WorkoutLog.logged` scope). A workout left empty is offered in "Move a workout" (`Dashboard#movable_days`), moves without "already logged this week" or "today already has a workout" (`Split#week_move_error`, through `logs_of_week`), and goes back with "Back to the plan" (`Split#undoable_week_moves`). The one-workout-per-split-per-day rule (`WorkoutLog#only_workout_of_its_split_that_day`) skips it too, so a workout moved onto its day can still be trained there. See [doc/empty-workout-move.md](../empty-workout-move.md).

### The desktop calendar keeps a fold button that does nothing

- From `home-page-minimalism`: the calendar starts folded (for the phone) and from desktop width CSS shows it anyway and hides the chevron (`_dashboard_calendar.scss`). The month name is still a collapse button with `aria-expanded="false"` (`pages/_calendar`), so a screen reader hears "collapsed" for a calendar that is shown, and a click toggles nothing visible.

## Exercise page
- Fixed on `desktop-calendar-header`: the card has two headings and the width picks one (`pages/_calendar`). Below desktop width the month name is the fold button, as before; from desktop width it is a plain heading (`d-none d-lg-block`), so nothing announces a fold and Tab goes straight to "Month". The desktop rule that hid the chevron is gone with the button. See [doc/desktop-calendar-header.md](../desktop-calendar-header.md).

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
