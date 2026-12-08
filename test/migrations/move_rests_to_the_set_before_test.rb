require "test_helper"
require Rails.root.join("db/migrate/20261208120000_move_rests_to_the_set_before")

# A set's rest became the rest after it (owner, 2026-12-08): existing rests move one set up, a first set's
# old rest is dropped, and a rest stopped but not yet given to a set goes onto the last set.
class MoveRestsToTheSetBeforeTest < ActiveSupport::TestCase
  setup do
    @migration = MoveRestsToTheSetBefore.new
    @migration.verbose = false
    user = User.create!(email: "lifter@example.com", password: "secret123")
    @log = user.workout_logs.create!(workout: "Push", date: Date.current - 1)
  end

  test "each rest moves to the set before it, about included; the first set's is dropped, the last has none" do
    entry = @log.workout_log_exercises.create!(name: "Bench press")
    [[60, true], [90, false], [120, true]].each.with_index(1) do |(rest, approx), number|
      entry.workout_sets.create!(set_number: number, weight_used: 80, reps_completed: 8, rest_seconds: rest, rest_approx: approx)
    end

    @migration.up
    assert_equal [[90, false], [120, true], [nil, false]], entry.workout_sets.order(:set_number).pluck(:rest_seconds, :rest_approx)
  end

  test "a stopped rest waiting for the next set goes onto the last set; a cardio timer's end is left for its form" do
    started = Time.current.change(usec: 0) - 10.minutes
    lift = @log.workout_log_exercises.create!(name: "Bench press", rest_started_at: started, rest_ended_at: started + 75.seconds)
    lift.workout_sets.create!(weight_used: 80, reps_completed: 8)
    cardio = @log.workout_log_exercises.create!(name: "Treadmill", rest_started_at: started, rest_ended_at: started + 600.seconds)

    @migration.up
    assert_equal 75, lift.workout_sets.sole.rest_seconds
    assert_nil lift.reload.rest_started_at
    assert_equal started + 600.seconds, cardio.reload.rest_ended_at
  end
end
