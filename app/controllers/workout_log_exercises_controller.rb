class WorkoutLogExercisesController < ApplicationController
  include ExercisePicker
  include LoggingDate

  before_action :set_entry, only: [:show, :update, :move, :destroy]

  # Adds to a workout: an exercise planned for the day (workout_exercise_id), or the exercises
  # chosen (or the one created) in the "Add exercises" modal. From a workout day's page
  # (workout_day_id) they go into that day's session on the page's date, which starts the
  # session if it has not started yet; the day's plan is not changed. A planned exercise dragged in
  # (workout_exercise_id) comes with the place it was dropped (to).
  def create
    if params[:workout_day_id]
      workout_day = current_user.workout_days.find(params[:workout_day_id])
      date = logging_date(workout_day)
      back = workout_day_path(workout_day, date:)
      workout_log = workout_day.log_on(date) || workout_day.workout_logs.new(date:)
    else
      workout_log = current_user.workout_logs.find(params[:workout_log_id])
    end
    back ||= workout_log_page(workout_log)
    @workout_log = workout_log # for cardio_workout?, which narrows what can be picked

    if params[:workout_exercise_id].present?
      entries = [workout_log.workout_log_exercises.new(workout_exercise_id: params[:workout_exercise_id])]
    else
      exercises, error = picked_exercises
      return redirect_to(back, alert: t("flash.workout_log_exercises.create.nothing_added", error:)) if error

      entries = exercises.map { |exercise| workout_log.workout_log_exercises.new(exercise:) }
    end

    # A new session is saved with its entries, as they were built on it.
    WorkoutLogExercise.transaction { workout_log.new_record? ? workout_log.save! : entries.each(&:save!) }
    # Dropped into the workout from "Still to do": it lands where it was dropped, and lights up.
    if params[:to].present?
      entries.first.move!(params[:to])
      flash[:moved] = entries.first.id
    end
    names = entries.map { |entry| helpers.name_text(entry.name) }.to_sentence
    redirect_to(workout_day ? back : workout_log_page(workout_log, anchor: "entry-#{entries.first.id}"),
                notice: t("flash.workout_log_exercises.create.added", names:))
  rescue ActiveRecord::RecordInvalid => e
    redirect_to back, alert: t("flash.workout_log_exercises.create.nothing_added", error: errors_of(e.record))
  end

  # The exercise's own page, for an exercise of a logged workout however it got there. It is the page of
  # a planned exercise (workout_exercises/show), so an exercise added while training has the same one.
  def show
    @log = @entry.workout_log
    @workout_day = @log.workout_day
    @date = @log.date
    @sets = @entry.workout_sets.includes(:set_tags).order(:set_number).to_a
    if @entry.cardio?
      @cardio_entries = @entry.cardio_entries.to_a
      @last_cardio = @cardio_entries.last
    else
      @previous = WorkoutLogExercise.previous_for(current_user, @entry.exercise_id, before: @date, name: @entry.name)
      @last_set = @sets.last || @previous&.workout_sets&.max_by(&:set_number)
    end
    render "workout_exercises/show"
  end

  # Changes the equipment used for this exercise in this workout, and its note, from its page. From a
  # planned exercise's page (it sends its workout_exercise_id and date) it returns there.
  def update
    planned = current_user.workout_exercises.find_by(id: params[:workout_exercise_id]) if params[:workout_exercise_id].present?
    # The note form sends only the note; the equipment form the equipment.
    note = params[:workout_log_exercise].key?(:notes)
    name = helpers.name_text(@entry.name)
    key = "flash.workout_log_exercises.update"
    message = if @entry.update(entry_params)
      { notice: t("#{key}.#{note ? 'note_saved' : 'updated'}", name:) }
    else
      { alert: t("#{key}.#{note ? 'note_not_saved' : 'not_updated'}", name:, error: errors_of(@entry)) }
    end
    redirect_to (planned ? workout_exercise_path(planned, date: text_param(:date).presence) : entry_page(@entry)), **message
  end

  # Moves an exercise in this workout: dropped there (on its page or its workout day's), or one place up
  # or down from its ⋯ menu. The plan keeps its own order.
  def move
    @entry.move!(params[:to])
    flash[:moved] = @entry.id # lights it up on the page (.just-moved)
    redirect_back_or_to back_after_change, status: :see_other
  end

  # Takes an exercise out of a workout. One planned for the day stays on the plan (and is offered
  # again); one added while training is simply gone. From a workout day's page it returns there.
  def destroy
    @entry.destroy
    notice = t("flash.workout_log_exercises.destroy.removed", name: helpers.name_text(@entry.name))
    redirect_back_or_to back_after_change, notice:, status: :see_other
  end

  private

  def cardio_workout? = @workout_log&.workout == WorkoutLog::CARDIO

  # Moving or removing returns to the very page it was done on (its address, ?from=dashboard
  # included), so Turbo refreshes that page in place: no jump to the top, and no extra step for the
  # back button. Without a referer: from a workout day's page (workout_day_id and date) back there,
  # otherwise to the logged workout.
  def back_after_change
    workout_day = current_user.workout_days.find_by(id: params[:workout_day_id]) if params[:workout_day_id].present?
    return workout_day_path(workout_day, date: text_param(:date).presence) if workout_day

    workout_log_page(@entry.workout_log_id, anchor: ("entry-#{@entry.id}" if @entry.persisted?))
  end

  def set_entry
    @entry = current_user.workout_log_exercises.find(params[:id])
  end

  def entry_params
    params.expect(workout_log_exercise: [*Equipped::ATTRIBUTES, :notes])
  end
end
