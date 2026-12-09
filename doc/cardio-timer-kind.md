# cardio-timer-kind

## 1. Summary

A logged exercise has one timer (`workout_log_exercises.rest_started_at` / `rest_ended_at`), and the exercise's muscle group decides what it means: a rest for a lift, a cardio time for cardio. Before this branch, changing an exercise's group across Cardio while that timer was open left the time to be read as the other kind:
- a rest could be saved as a cardio row;
- a cardio time could be saved as a rest.

Now, changing an exercise's group into or out of Cardio closes the open timer of each of its logged exercises as **what it was**:
- **into Cardio:** a running rest is saved on its last set, as Stop would;
- **out of Cardio:** a cardio time is dropped, since there is no row to take it.

There is no migration and no new column. Tested (`bin/rails test` 235 runs, 0 failures; rubocop and brakeman clean), checked in Chrome, and tried by the owner on the worktree server.

## 2. Timeline

1. After finalizing fix 8 (`leave-page-alerts`, PR #63), the owner asked to move on to fix 9 of the audit's 16: "The cardio timer shares the rest timer's columns" (Potential issues, Exercise page, from `cardio-timer`).
2. Plan mode. Read `WorkoutLogExercise#cardio?`, `#stop_rest!`, `#timer_seconds`, `#take_rest!`, `RestTimersController` and `Exercise`'s callbacks. The plan was to close the timer when the group crosses Cardio, with no new columns. It was approved.
3. Test first: a new integration test, which failed (the rest was still open after the move into Cardio).
4. The fix, then the full suite, rubocop and brakeman. One rubocop offense: a line too long, fixed by naming the condition `crossed_cardio?`.
5. Chrome check on port 3001 (section 7). The owner tried it and asked to finalize it and move on.

## 3. Starting point

- `WorkoutLogExercise#cardio?` is `exercise&.cardio? || cardio_entries.any?`: the exercise is in the Cardio group, or it already has cardio rows. It is read every time, never stored.
- **A lift's timer** is a rest:
  - it runs while `rest_started_at` is set;
  - Stop (`stop_rest!`) writes the seconds onto the last set and clears both columns.
- **A cardio exercise's timer** is a cardio time:
  - it runs while `rest_started_at` is set;
  - Stop keeps both columns, so the time waits for the Add form;
  - Add (`take_rest!`) takes it and clears them.
- Any user can change an exercise's muscle group (Edit exercise). If a lift with a running rest became Cardio, its page showed a running cardio timer, and Stop + Add saved the rest as a cardio row. If a cardio exercise with an open timer left Cardio, its page showed a running rest, and Stop put the cardio time on the last set as a rest.

## 4. Changes

### `app/models/workout_log_exercise.rb`

The lift branch of `stop_rest!` became its own public method, `end_rest!`, so the exercise can call it. Behaviour is unchanged.

```ruby
def stop_rest!
  return unless rest_running?
  if cardio?
    update!(rest_ended_at: Time.current)
    return
  end
  end_rest!
end

# A lift's rest until now goes onto its last set and the timer is done; returns that set.
def end_rest!
  transaction do
    last_set = workout_sets.reorder(:set_number).last
    last_set&.update!(rest_seconds: (Time.current - rest_started_at).round, rest_approx: false)
    update!(rest_started_at: nil, rest_ended_at: nil)
    last_set
  end
end
```

### `app/models/exercise.rb`

```ruby
after_update :close_open_timers, if: :crossed_cardio?

def crossed_cardio? = saved_change_to_muscle_group? && cardio? != (muscle_group_before_last_save == "Cardio")

def close_open_timers
  workout_log_exercises.where.not(rest_started_at: nil).where.missing(:cardio_entries).find_each do |entry|
    if cardio? && entry.rest_running?
      entry.end_rest!
    else
      entry.update!(rest_started_at: nil, rest_ended_at: nil)
    end
  end
end
```

- `crossed_cardio?` is true only when the group changed from Cardio to something else, or from something else to Cardio. Chest to Shoulders does nothing.
- Only logged exercises with an open timer and **no cardio rows** are touched. One with rows stays cardio by `WorkoutLogExercise#cardio?` whatever the group, so its timer still means cardio and is left alone.
- **Into Cardio** (the entry was a lift): a running rest goes onto its last set through `end_rest!`.
- **Out of Cardio** (the entry was cardio): both columns are cleared.

### `test/integration/cardio_flow_test.rb`

New test: "moving an exercise into or out of Cardio closes its open timer as what it was" (section 7).

### `doc/Issues/Issues.md`

The item moved to "Issues resolved", and one potential issue was added (section 9).

## 5. Decisions

- **Close the timer when the kind changes, rather than separate cardio columns.** Separate columns would have needed a migration on the shared development database, a second set of code paths in the timer controller and views, and still a rule for what happens to the time at the switch. The group change is the only moment the kind can change, so closing the timer there is enough.
- **A rest is saved, not thrown away.** It is exactly what Stop does, so the user loses nothing they timed.
- **A cardio time is dropped.** A cardio row needs its own record, and the exercise is no longer cardio. A rest is the wrong meaning for it. The minutes have to be typed in again if the exercise is moved back (recorded as a potential issue).
- **Every user's logged exercises are covered.** A shared exercise is edited by anyone, and the misreading would happen on any user's page.
- **No question was put to the owner.** The behaviour follows from what Stop already does. It is written here and in the PR.

## 6. How it works now

| Change | Open timer on a logged exercise of it | Result |
|---|---|---|
| Lift → Cardio | rest running | rest saved on its last set; timer idle (shown as an idle cardio timer) |
| Cardio → lift group | cardio timer running or stopped, no cardio rows | timer cleared; the page shows an idle rest timer |
| Cardio → lift group | entry already has cardio rows | kept: it is still cardio by its rows |
| Group change that does not cross Cardio | anything | unchanged |

## 7. Tests and verification

- **New test** (`CardioFlowTest`), with frozen time:
  1. Bench with a set, rest started, 90 s, group set to Cardio: the timer is cleared, the set has `rest_seconds` 90, and the page has no running timer.
  2. Treadmill planned, cardio timer started, 60 s, group set to Legs: both columns are nil and the page has no running timer.
  3. Rower with a cardio row and a stopped 2-minute timer, group set to Back: `timer_seconds` is still 120.
  4. Squat with a running rest, group set to Core: still running.

  It failed before the fix and passes after.
- **Suite and checks:** `bin/rails test` 235 runs, 2998 assertions, 0 failures. Rubocop: no offenses. Brakeman: 0 warnings.
- **Chrome 158** (desktop window), server from the worktree on port 3001, signed in as the dev admin:
  1. Created a private "Test row" (Back) on today's Lower through the picker, added 40 kg × 10, and started the rest.
  2. Opened Edit exercise directly (as another tab would; a tap on the pencil asks about the running rest first) and set Cardio. The page showed an idle cardio timer ("Start cardio timer", "Add manually").
  3. Started the cardio timer, then set the group back to Back. The rest timer showed idle, and the set showed the earlier rest, 0:14.
  4. Deleted the test entry and the test exercise afterwards.
- **Not verified:** phone width (no screen changed), and other browsers.

## 8. Every file changed (5)

- `app/models/exercise.rb`: `crossed_cardio?` and `close_open_timers`.
- `app/models/workout_log_exercise.rb`: `end_rest!` split out of `stop_rest!`.
- `test/integration/cardio_flow_test.rb`: the new test.
- `doc/Issues/Issues.md`: item moved to resolved, and one potential issue added.
- `doc/cardio-timer-kind.md`: this document.

## 9. Known gaps

- **Moving an exercise out of Cardio drops a timed cardio time,** running or stopped and not yet added, for every user of that exercise. Added to Potential issues (General) as "Moving an exercise out of Cardio drops a timed cardio time".
- Moving into Cardio saves the rest, which then shows only once the exercise is a lift again: a cardio page lists cardio rows, not sets.

Items moved in `doc/Issues/Issues.md`: "The cardio timer shares the rest timer's columns" (Potential issues, Exercise page) moved to "Issues resolved", Exercise page. Potential issue added: "Moving an exercise out of Cardio drops a timed cardio time" (General).
