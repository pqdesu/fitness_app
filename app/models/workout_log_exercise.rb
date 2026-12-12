class WorkoutLogExercise < ApplicationRecord
  include Lift
  include Positioned

  belongs_to :workout_log
  # Optional: an exercise can be logged without having been planned.
  belongs_to :workout_exercise, optional: true
  has_many :workout_sets, dependent: :destroy
  # A cardio exercise's rows (incline, speed, time) in place of sets.
  has_many :cardio_entries, -> { order(:entry_number) }, dependent: :destroy, inverse_of: :workout_log_exercise

  # Runs before Lift's normalisation, so the copied values are the ones that get checked.
  before_validation :copy_from_plan, on: :create, prepend: true

  validate :workout_exercise_fits_the_log
  # Checked when adding only, so entries that were doubled before this rule can still be edited.
  validate :not_already_in_log, on: :create

  normalizes :notes, with: ->(notes) { notes.strip.presence }
  validates :notes, length: { maximum: 500 }

  # The heaviest set of this exercise; between equal weights (or sets with no weight), the most reps.
  def top_set
    workout_sets.max_by { |set| [set.weight_used || 0, set.reps_completed] }
  end

  # Entries with a set or a cardio row.
  scope :with_entries, lambda {
    where(id: WorkoutSet.select(:workout_log_exercise_id)).or(where(id: CardioEntry.select(:workout_log_exercise_id)))
  }

  # The user's latest logged entry of an exercise with sets, on a workout dated before a day. A lift with
  # no exercise (deleted, or a plan row loaded without one) is matched by its name instead.
  def self.previous_for(user, exercise_id, before:, name: nil)
    lift = exercise_id ? { exercise_id: } : { name: }
    return if lift.values.first.nil?

    joins(:workout_log).where(lift).where(workout_logs: { user_id: user.id, date: ...before })
                       .where(id: WorkoutSet.select(:workout_log_exercise_id))
                       .order("workout_logs.date DESC, workout_log_exercises.id DESC").first
  end

  # Its rows keep it cardio once its exercise is deleted or moved out of the Cardio group.
  def cardio? = exercise&.cardio? || cardio_entries.any?

  # Cardio has no equipment: it says so wherever a lift's equipment is written.
  def equipment_label(&translate) = cardio? ? (translate || :itself.to_proc).call("Cardio") : super

  # rest_started_at and rest_ended_at are this logged exercise's timer: the rest after a set of a
  # lift, or the time of a cardio exercise (a logged exercise is one or the other).
  def rest_running? = rest_started_at.present? && rest_ended_at.nil?

  # Stop. A lift's rest goes straight onto its last set, the one it followed (owner, 2026-12-08), and the
  # timer is done. A cardio timer keeps its end, for its Add form to take (CardioEntriesController#create).
  # Returns the set that took the rest, if any.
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

  # A stopped timer in seconds, to fill the cardio form with; nil when there is none.
  def timer_seconds
    (rest_ended_at - rest_started_at).round if rest_started_at && rest_ended_at
  end

  # A cardio timer's time, taken by the row it is added to; the timer is then done.
  def take_rest!
    seconds = (rest_ended_at - rest_started_at).round if rest_ended_at && rest_started_at
    update!(rest_started_at: nil, rest_ended_at: nil) if rest_started_at
    seconds
  end

  private

  def siblings = WorkoutLogExercise.where(workout_log_id:)

  # An entry started from the plan takes the plan's exercise and equipment,
  # so nothing has to be retyped at the gym.
  def copy_from_plan
    return if workout_exercise.nil? || name.present? || exercise_id.present?

    self.exercise = workout_exercise.exercise
    self.name = workout_exercise.name
    copy_equipment_from(workout_exercise)
  end

  # A log is one session of a workout, so it only links to exercises planned for that workout:
  # the day it was started from, or the same workout in another of the user's splits.
  def workout_exercise_fits_the_log
    return if workout_log.nil? || workout_exercise.nil?

    day = workout_exercise.workout_day
    return if day.id == workout_log.workout_day_id
    return if day.split.user_id == workout_log.user_id && WorkoutDay.names_for(workout_log.workout).include?(day.day)

    errors.add(:workout_exercise, :wrong_workout)
  end

  def not_already_in_log
    return if workout_log.nil? || exercise_id.nil?
    return unless workout_log.workout_log_exercises.where(exercise_id:).exists?

    errors.add(:base, :already_in_workout, name: I18n.t(name, scope: :names, default: name))
  end
end
