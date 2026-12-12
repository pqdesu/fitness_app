class WorkoutDay < ApplicationRecord
  belongs_to :split
  has_one :user, through: :split
  has_many :workout_exercises, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :workout_day
  has_many :exercises, through: :workout_exercises
  # Logged workouts belong to the user: they stay when the day is deleted.
  has_many :workout_logs, dependent: :nullify
  # Weeks this workout was trained on another weekday (see WorkoutDayMove).
  has_many :workout_day_moves, dependent: :delete_all

  # Changing the plan's weekdays starts this week and the next from the plan again: a move made for
  # one week could otherwise land on a weekday the plan now uses. Past weeks keep theirs (PlanVersion).
  after_save :clear_moves_of_split, if: :saved_change_to_weekday?
  after_save :record_plan, if: :saved_change_to_weekday?
  after_destroy :record_plan

  # A workout day is one of a fixed set of workouts, not a name the user types. That keeps a
  # workout comparable over time: a Push session is the same workout in whichever split it was done.
  NAMES = ["Push", "Pull", "Legs", "Lower", "Upper", "Anterior", "Posterior", "Full Body"].freeze
  # Two names for the same workout.
  SAME_WORKOUT = [%w[Legs Lower]].freeze

  validates :day, inclusion: { in: NAMES, message: :not_listed }

  # Every name the given workout goes by, e.g. "Lower" => ["Legs", "Lower"].
  def self.names_for(name)
    SAME_WORKOUT.find { |names| names.include?(name) } || [name]
  end
  # 0 = Sunday .. 6 = Saturday, as in Date#wday. One workout per weekday in a split.
  validates :weekday, inclusion: { in: 0..6, message: :not_a_day },
                      uniqueness: { scope: :split_id, message: :taken }

  def weekday_name
    I18n.t("date.day_names")[weekday]
  end

  # The date this workout is trained in the week (Sunday to Saturday) of the given date: its own
  # weekday, or the one it was moved to for that week.
  def date_in_week_of(date)
    date.beginning_of_week(:sunday) + (split.week_plan(date).key(self) || weekday)
  end

  # The user's session of this workout on the given date. There is one session per workout per
  # day, whichever split it was started from (see WorkoutLog).
  def log_on(date)
    user.workout_logs.session_of(day, date)
  end

  private

  def clear_moves_of_split
    this_week = WorkoutDayMove.week_start_of(Date.current)
    WorkoutDayMove.where(workout_day_id: split.workout_day_ids, week_start: this_week..).delete_all
  end

  # A split being deleted records its plan once, itself (Split).
  def record_plan
    user_id = Split.where(id: split_id).pick(:user_id)
    PlanVersion.record!(user_id) if user_id
  end
end
