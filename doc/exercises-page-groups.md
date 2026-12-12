# exercises-page-groups

## 1. Summary

The Exercises page (`/exercises`, the catalogue) is no longer split into pages of 30. It shows every exercise the user can see, folded by muscle group as before, so a group is never cut across two pages and its count chip always counts the whole group. This was the owner's choice (2026-12-12: "Stop paging"), over paging by whole groups.

- `bin/rails test`: 236 runs, 0 failures. rubocop and brakeman are clean. One test was added, and the catalogue lines of an existing test were changed, with the owner's permission (section 5). Both failed before the change.
- Checked in Chrome at desktop width and 390px. The owner tried it before finalizing.

## 2. Timeline

1. The owner gave the go for fix 16, the last of the audited potential issues, "Exercises page pages a big muscle group". This branch starts from `origin/master` at `8b4e9f3`, which already has PR #60 merged.
2. The code was read (section 3). In plan mode the owner was asked how the page should page. They chose **Stop paging** over **Page by group**.
3. An existing test, "long lists are split into pages", checked the catalogue's paging at 30. Following CLAUDE.md ("If a test contradicts what the owner asked for, ask before changing it"), the owner was asked. They allowed its catalogue lines to be changed to check the opposite. The plan was approved.
4. Tests first: the changed lines and a new test failed (30 rows instead of 37; Chest's chip counting only page 1).
5. Built in the controller and the view, and the CLAUDE.md code map was updated. Tests, rubocop and brakeman were clean. Checked in Chrome. The owner tried it and asked to finalize.

## 3. Starting point

- `ExercisesController#index`:
  ```ruby
  @exercises = paginate(Exercise.visible_to(current_user).order(:muscle_group, :name, :id), per: 30)
  @usage = WorkoutExercise.where(exercise_id: @exercises.map(&:id)).group(:exercise_id).count
  ```
- `exercises/index.html.erb` groups that page's exercises (`group_by(&:group)`), one folded Bootstrap collapse per muscle group with a count chip (`group_exercises.size`), then `render "shared/pagination"`.
- With more than 30 visible exercises, a group could start on page 1 and continue on page 2. Its chip on each page counted only that page's part, and the group heading appeared on both pages.
- The dev catalogue has 47 exercises in 8 groups (Legs 10, Back 9…). The dev admin sees 29 of them (the rest are other users' own), so on `master` the admin did not reach a second page, but a user with more own exercises could.

## 4. Changes

1. **`app/controllers/exercises_controller.rb`:**
   - `include Paginated` is removed; nothing else in this controller paged.
   - `index`:
     ```ruby
     # The whole catalogue, not paged: its muscle groups fold, so a group is never cut across pages (owner, 2026-12-12).
     @exercises = Exercise.visible_to(current_user).order(:muscle_group, :name, :id).to_a
     ```
     `.to_a` loads it once, since the view and `@usage` both read it.
2. **`app/views/exercises/index.html.erb`:** `<%= render "shared/pagination" %>` is removed.
3. **`CLAUDE.md` (code map):** "`Paginated` … pages History, the catalogue and the users list" now reads "pages History and the users list. The catalogue (`exercises#index`) is not paged: its muscle groups fold, so a group is never cut across pages (owner, 2026-12-12)."
4. **`test/integration/navigation_flow_test.rb`:** see section 7.

`Paginated` and `shared/_pagination` stay: History (`WorkoutLogsController#index`) and the admin's users page (`Admin::UsersController#index`) still page.

## 5. Decisions

- **Stop paging (owner, 2026-12-12).** Rejected: "Page by group", where each page holds whole groups adding up to about 30. That needs pages built from group sizes, which is more code for a page that is already short when folded.
- **Changing the existing test (owner, 2026-12-12).** The last lines of "long lists are split into pages" checked that the catalogue showed 30 rows and "Page 1 of 2" with 35 extra exercises. That is the paging the owner chose to drop, so the owner was asked, and allowed those lines to check the opposite. The History part of the same test is unchanged.
- **The groups stay folded.** That is what keeps the page short. A search box was not added (not asked; the "Add exercises" picker already has one).
- **No limit.** The catalogue is plain rows, folded. If it grows into the hundreds, the page grows too (section 9).

## 6. How it works now

- Account → Exercises (or `/exercises`): every muscle group's heading with its full count, folded. Opening one shows all its exercises. There are no page links.
- A `?page=` in the address is ignored, and the same full page shows.
- History and the admin's users page still show 20 and 30 per page with their page links.

## 7. Tests and verification

- `test/integration/navigation_flow_test.rb`:
  - **Changed (owner's permission):** the catalogue lines of "long lists are split into pages". With 35 more Chest exercises, the page has as many rows as `Exercise.visible_to(@user).count` and no `.pagination-bar`. Before the change it found 30 rows.
  - **New:** "the Exercises page shows a whole muscle group, however big". With 35 more Chest exercises, the Chest heading's chip reads the full Chest count and `#exercises-chest` has that many rows, at `/exercises` and at `/exercises?page=2`. Before the change the chip counted only the page's part.
- Full suite: 236 runs, 3000 assertions, 0 failures. `bundle exec rubocop`: no offenses. `bundle exec brakeman`: no warnings.
- Chrome, on the worktree server (3001), as the dev admin:
  - 29 rows (`Exercise.visible_to(admin).count` is 29), no page links;
  - every group's chip matched its rows: Back 4, Biceps 2, Cardio 5, Chest 3, Core 3, Legs 7, Shoulders 4, Triceps 1;
  - in a 390px frame, Legs opened with all 7 rows.
- **Not verified:** a split group in the browser (the dev admin has fewer than 30; the tests cover it); a very large catalogue's load time.

## 8. Every file changed (6)

App:
- `app/controllers/exercises_controller.rb`: loads the whole catalogue, and no longer includes `Paginated`.
- `app/views/exercises/index.html.erb`: no page links.

Tests:
- `test/integration/navigation_flow_test.rb`: the catalogue lines changed (with permission), and one new test.

Docs:
- `CLAUDE.md`: the code map's `Paginated` line.
- `doc/exercises-page-groups.md`: this file.
- `doc/Issues/Issues.md`: the issue moved to resolved, and one potential issue added.

## 9. Known gaps

- The page has no upper limit. A catalogue of hundreds of exercises loads all their rows (folded) and their plan counts in one go. Added to Issues.md as a potential issue.
- Not checked in the browser with a group that would have split (covered by the tests).

Issues.md: "Exercises page pages a big muscle group" moved from "Potential issues → General" to "Issues resolved → Exercises", with "(owner, 2026-12-12: stop paging)". One potential issue was added under "General": "The Exercises page loads the whole catalogue".
