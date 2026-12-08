# The rest timer between sets of a logged exercise: Start rest after a set, Stop before the next, and
# Stop saves the rest on the set it followed (WorkoutLogExercise#stop_rest!, owner 2026-12-08). Only the
# times are saved; the page counts in between (timer_controller.js). A tap answers with a Turbo Stream that
# redraws only the timer (and the set that took the rest), so what is typed in Add set stays (owner,
# 2026-12-08). A cardio exercise uses the same two columns for its own timer: Stop fills the Add form
# with the time, and Add saves it (CardioEntriesController#create); it redraws the page.
class RestTimersController < ApplicationController
  include LoggingDate

  def create
    entry.update!(rest_started_at: Time.current, rest_ended_at: nil)
    answer
  rescue ActiveRecord::RecordInvalid => e
    # The workout could not be started: the date is still to come, or this split already has
    # another workout logged that day.
    redirect_to workout_exercise_path(params[:workout_exercise_id], date: text_param(:date).presence),
                alert: t("flash.rest_timers.create.not_started", error: errors_of(e.record))
  end

  def update
    answer(entry.stop_rest!)
  end

  # "No rest": the timer is thrown away and no set takes it.
  def destroy
    entry.update!(rest_started_at: nil, rest_ended_at: nil)
    answer
  end

  private

  # From a planned exercise (a cardio one with nothing logged yet) Start logs the workout on the
  # page's date and the exercise in it, as its first row would (WorkoutExercise#entry_on!).
  def entry
    @entry ||= if params[:workout_log_exercise_id]
      current_user.workout_log_exercises.find(params[:workout_log_exercise_id])
    else
      planned = current_user.workout_exercises.find(params[:workout_exercise_id])
      planned.entry_on!(logging_date(planned.workout_day))
    end
  end

  # The planned exercise whose page the timer was tapped on, if it was.
  def planned
    return @planned if defined?(@planned)

    @planned = (current_user.workout_exercises.find_by(id: params[:workout_exercise_id]) if params[:workout_exercise_id].present?)
  end

  # A lift's timer tapped on its page: the timer box, and the set that took the rest. Anything else
  # (cardio, or rest_alert_controller.js's fetch) goes back to the exercise page.
  def answer(rested_set = nil)
    return back if entry.cardio?

    date = text_param(:date).presence if planned
    timer = { entry:, back: planned ? { workout_exercise_id: planned.id, date: } : {} }
    respond_to do |format|
      format.turbo_stream do
        streams = [turbo_stream.replace(helpers.dom_id(entry, :rest_timer), partial: "workout_sets/rest_timer", locals: timer)]
        set = { set: rested_set, workout_exercise: planned, date: }
        streams << turbo_stream.replace(rested_set, partial: "workout_sets/set", locals: set) if rested_set
        render turbo_stream: streams
      end
      format.html { back }
    end
  end

  # Back to the exercise page it was on (it sends workout_exercise_id and date), else the logged exercise's own page.
  def back
    path = planned ? workout_exercise_path(planned, date: text_param(:date).presence) : entry_page(entry)
    redirect_to path, status: :see_other
  end
end
