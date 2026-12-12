# The plan's history (owner, 2026-12-09): from starts_on on, the user's plan was this split with these
# weekdays ("1" => workout day id). DayStates reads it for days before today, so an old week is judged
# by the plan it had. Written by record! whenever the plan may have changed: the active split, a split
# made or deleted, a workout day made, deleted or put on another weekday (callbacks on User, Split and
# WorkoutDay; a change made with update_all or SQL records nothing).
class PlanVersion < ApplicationRecord
  belongs_to :user
  belongs_to :split, optional: true

  # The user's plan now, from today, unless the latest version already says so. Several changes in
  # one day are one version: the last.
  def self.record!(user_id)
    user = User.find_by(id: user_id) or return
    split = user.current_split
    weekdays = split ? split.workout_days.pluck(:weekday, :id).to_h.transform_keys(&:to_s) : {}
    today = Date.current
    latest = user.plan_versions.where(starts_on: ..today).order(:starts_on).last
    return if latest && latest.split_id == split&.id && latest.weekdays == weekdays

    user.plan_versions.find_or_initialize_by(starts_on: today).update!(split:, weekdays:)
  end

  # Split#week_plan for this version: weekday => workout day, with that week's moves. A workout day
  # deleted since is left out.
  def week_plan(date)
    moved = WorkoutDayMove.where(workout_day_id: days.keys, week_start: WorkoutDayMove.week_start_of(date))
                          .pluck(:workout_day_id, :weekday).to_h
    weekdays.sort_by { |weekday, id| [weekday.to_i, id] }.each_with_object({}) do |(weekday, id), plan|
      next unless days[id]

      plan[moved.fetch(id, weekday.to_i)] ||= days[id]
    end
  end

  private

  def days = @days ||= WorkoutDay.where(id: weekdays.values).index_by(&:id)
end
