module CalendarHelper
  # The tooltip and spoken label of a day of the calendar: its date, and what it holds. A missed
  # day says it can be added; workout_day is the plan's workout on a planned or missed day.
  def day_title(date, state, logs, workout_day)
    label = l(date, format: :weekday_long).upcase_first
    what = day_what(state, logs, workout_day)
    what ? "#{label}: #{what}" : label
  end

  # The page a logged workout is trained on: its workout day's page on its date or, outside the
  # split, its own page. Home's Continue and its week strip lead there.
  def training_path(log)
    log.workout_day ? workout_day_path(log.workout_day, date: log.date) : workout_log_path(log, from: "dashboard")
  end

  private

  def day_what(state, logs, workout_day)
    names = logs.map { |log| name_text(log.workout) }.to_sentence
    if logs.any?(&:logged?) then t("calendar_helper.workouts", count: logs.size, names:)
    elsif state == :missed then t("calendar_helper.missed", day: name_text(workout_day.day))
    elsif state == :planned then t("calendar_helper.planned", day: name_text(workout_day.day))
    end
  end
end
