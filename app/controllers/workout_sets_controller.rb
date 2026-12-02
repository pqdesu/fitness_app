class WorkoutSetsController < ApplicationController
  include LoggingDate

  # Adds a set. From an exercise of a workout day it goes into that workout's session of the
  # page's date (see LoggingDate), which is created on the first set; never on a date to come.
  # From a logged workout it goes into that entry.
  def create
    workout_set = nil
    back = nil

    WorkoutSet.transaction do
      if params[:workout_exercise_id]
        planned = current_user.workout_exercises.find(params[:workout_exercise_id])
        date = logging_date(planned.workout_day)
        back = workout_exercise_path(planned, date:)
        # One session per workout per day: this joins that day's log of the workout if there is one.
        # A date to come is refused by WorkoutLog, so nothing is logged ahead of the day.
        entry = planned.entry_on!(date)
      else
        entry = current_user.workout_log_exercises.find(params[:workout_log_exercise_id])
        back = workout_log_page(entry.workout_log_id, anchor: "entry-#{entry.id}")
      end

      workout_set = entry.workout_sets.new(workout_set_params)
      # The rest timer, stopped before this set; a rest typed in by hand comes first.
      measured = entry.take_rest!
      workout_set.rest_seconds ||= measured
      # A set that is not saved must not leave an empty workout behind.
      raise ActiveRecord::Rollback unless workout_set.save
    end

    if workout_set.persisted?
      redirect_to back, notice: t("flash.workout_sets.create.added", number: workout_set.set_number)
    else
      redirect_to back, alert: t("flash.workout_sets.create.not_added", error: errors_of(workout_set))
    end
  rescue ActiveRecord::RecordInvalid => e
    # The workout could not be started: the date is still to come, or this split already has
    # another workout logged that day.
    redirect_to back, alert: t("flash.workout_sets.create.not_added", error: errors_of(e.record))
  end

  # Corrects the weight (and its bodyweight mark), reps or note of a set that is already recorded.
  def update
    workout_set = current_user.workout_sets.find(params[:id])
    message = if workout_set.update(workout_set_params(workout_set))
      { notice: t("flash.workout_sets.update.updated", number: workout_set.set_number) }
    else
      { alert: t("flash.workout_sets.update.not_updated", error: errors_of(workout_set)) }
    end
    redirect_back_or_to page_of(workout_set), status: :see_other, **message
  end

  def destroy
    workout_set = current_user.workout_sets.find(params[:id])
    workout_set.destroy
    redirect_back_or_to page_of(workout_set), notice: t("flash.workout_sets.destroy.deleted"), status: :see_other
  end

  private

  # Saving or deleting a set returns to the very page it was done on (the exercise page, the logged
  # workout, or its exercise's Edit page), so Turbo morphs it in place. Without a referer: the
  # exercise page says so itself by sending its workout_exercise_id (see workout_sets/_set);
  # otherwise it was the logged workout page.
  def page_of(workout_set)
    planned = current_user.workout_exercises.find_by(id: params[:workout_exercise_id]) if params[:workout_exercise_id].present?
    return workout_exercise_path(planned, date: text_param(:date).presence) if planned

    entry = workout_set.workout_log_exercise
    workout_log_page(entry.workout_log_id, anchor: "entry-#{entry.id}")
  end

  def workout_set_params(workout_set = nil)
    set_params = params.expect(workout_set: [:reps_completed, :weight_used, :weight_sign, :bodyweight, :notes, :rest_minutes,
                                             :rest_clock, { set_tag_ids: [] }])
    rest = set_params.extract!(:rest_minutes, :rest_clock)
    weight_with_sign(set_params).merge(rest_from_picker(rest)).merge(rest_from_clock(rest, workout_set))
  end

  # The weight's sign (owner, 2026-12-02): with the BW switch on, "BW +" adds the weight to the body and "BW −"
  # takes it off (an assisted pull-up). The box holds the number alone; this gives it its sign. Without the
  # sign (another client) a signed weight is taken as it comes.
  def weight_with_sign(set_params)
    sign = set_params.delete(:weight_sign)
    bodyweight = ActiveModel::Type::Boolean.new.cast(set_params[:bodyweight])
    return set_params unless bodyweight && WorkoutSet::WEIGHT_SIGNS.include?(sign)

    magnitude = set_params[:weight_used].to_s.strip.delete_prefix("-").presence
    set_params[:weight_used] = sign == "minus" ? "-#{magnitude}" : magnitude if magnitude
    set_params
  end

  # Add set's rest picker, on an earlier day: whole minutes, a rest typed in, "~3 min"; "–" is none.
  # Not sent: the rest is left as it is.
  def rest_from_picker(picker)
    return {} unless picker.key?(:rest_minutes)
    return { rest_seconds: nil, rest_approx: false } if picker[:rest_minutes].blank?

    { rest_seconds: picker[:rest_minutes].to_i * 60, rest_approx: true }
  end

  # A set's Edit: its rest in one box as a clock, "03:00" (owner, 2026-12-02); digits are read as minutes and
  # seconds, and empty takes the rest off. Sent as it was (a note, a tag or the weight saved), it leaves the
  # rest as it is. A rest typed in whole minutes stays "about" that while its seconds are 00.
  def rest_from_clock(clock, workout_set)
    return {} unless workout_set && clock.key?(:rest_clock)

    digits = clock[:rest_clock].to_s.delete("^0-9")
    return { rest_seconds: nil, rest_approx: false } if digits.empty?

    minutes, seconds = digits.rjust(3, "0").then { |d| [d[0...-2].to_i, d[-2..].to_i] }
    total = (minutes * 60) + seconds
    return {} if total == workout_set.rest_seconds

    { rest_seconds: total, rest_approx: workout_set.rest_approx && seconds.zero? }
  end
end
