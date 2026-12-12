require "test_helper"

# The plan's history: from which date the user's plan was which split with which weekdays, so old
# weeks of the calendar are judged by the plan they had (owner, 2026-12-09).
class PlanVersionTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lifter@example.com", password: "secret123")
  end

  test "a change of the plan is recorded from that day, once a day, and only when it changes" do
    travel_to Time.zone.local(2026, 11, 2, 12) do
      split = @user.splits.create!(name: "PPL")
      push = split.workout_days.create!(day: "Push", weekday: 1)
      pull = split.workout_days.create!(day: "Pull", weekday: 3)
      # three changes on one day are one version: the last
      assert_equal [[Date.new(2026, 11, 2), split.id, { "1" => push.id, "3" => pull.id }]],
                   @user.plan_versions.pluck(:starts_on, :split_id, :weekdays)

      # a split that is not the plan changes nothing
      other = @user.splits.create!(name: "Upper Lower")
      other.workout_days.create!(day: "Upper", weekday: 2)
      assert_equal 1, @user.plan_versions.count
    end

    travel_to Time.zone.local(2026, 11, 9, 12) do
      push = @user.workout_days.find_by!(day: "Push")
      push.update!(day: "Push", updated_at: Time.current) # saved, the weekday unchanged
      assert_equal 1, @user.plan_versions.count
      push.update!(weekday: 2)
      assert_equal [Date.new(2026, 11, 2), Date.new(2026, 11, 9)], @user.plan_versions.order(:starts_on).pluck(:starts_on)
    end
  end
end
