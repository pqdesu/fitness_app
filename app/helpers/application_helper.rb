module ApplicationHelper
  # Gives a sub-page its back button, an arrow the layout draws above the page header. It returns
  # to the page the user was on before (back_controller.js, back_trail.js); `path`, the page this
  # one sits under, is where it goes when there was none, such as a link opened directly.
  def back_to(path)
    back = t("application_helper.back")
    content_for :back, link_to(tag.i(class: "fa-solid fa-arrow-left", aria: { hidden: true }), path,
                               class: "back-link", aria: { label: back }, title: back,
                               data: { controller: "back", action: "back#go" }), flush: true
  end

  # When a workout was done, by its timer: "6:02 PM ~ 7:15 PM · 1 h 3 min · paused 10 min" (start
  # ~ end, the time recorded and the time paused, both to the second), "Started 6:02 PM" while it runs,
  # nil when the timer was not used. Past midnight each time gets its date as a badge:
  # 11:30 PM [20/11] ~ 1:00 AM [21/11].
  def workout_time(log)
    return if log.started_at.nil?

    paused = t("application_helper.paused", time: duration_text(log.paused_seconds)) if log.paused_seconds.positive?
    return time_parts([t("application_helper.started", time: clock_time(log.started_at)), paused]) if log.timer_running?

    ended = log.timer_end
    next_day = ended.to_date != log.started_at.to_date
    start = safe_join([clock_time(log.started_at), (day_badge(log.started_at) if next_day)].compact, " ")
    finish = safe_join(["~", clock_time(ended), (day_badge(ended) if next_day)].compact, " ")
    time_parts([start, finish, tag.strong(duration_text(log.recorded_seconds), class: "time-length"), paused],
               dot_after_first: false)
  end

  # The parts of a time line, each kept whole on its line with the "·" that follows it, so a
  # wrapped line never starts with a separator. The first part of a range ("6:02 PM" before
  # "~ 7:15 PM") takes no dot.
  def time_parts(parts, dot_after_first: true)
    parts = parts.compact
    safe_join(parts.each_with_index.map do |part, index|
      dot = index < parts.size - 1 && (index.positive? || dot_after_first)
      tag.span(dot ? safe_join([part, " ·"]) : part, class: "time-part")
    end, " ")
  end

  # A length of time exactly, to the second, never rounded: "45 min", "1 h 3 min 10 s", "20 s".
  def duration_text(seconds)
    hours, rest = seconds.divmod(3600)
    minutes, secs = rest.divmod(60)
    parts = [[hours, "h"], [minutes, "min"], [secs, "s"]].select { |value, _| value.positive? }
    parts.map { |value, unit| "#{value} #{t("application_helper.units.#{unit}")}" }.join(" ").presence ||
      "0 #{t('application_helper.units.s')}"
  end

  # The rest before a set: to the second when measured, "~3 min" when typed in whole minutes.
  def rest_text(set)
    set.rest_approx ? "~#{set.rest_seconds / 60} #{t('application_helper.units.min')}" : duration_text(set.rest_seconds)
  end

  # Seconds as a clock reads them: 0:42:13. The same as timer_controller.js shows while it runs.
  def clock_duration(seconds)
    format("%<h>d:%<m>02d:%<s>02d", h: seconds / 3600, m: seconds / 60 % 60, s: seconds % 60)
  end

  # A rest clock: 2:15, or 1:02:15 from an hour (timer_controller.js, data-timer-format-value="short").
  def short_clock(seconds)
    seconds < 3600 ? format("%<m>d:%<s>02d", m: seconds / 60, s: seconds % 60) : clock_duration(seconds)
  end

  # A cardio row's time as a treadmill shows it: 12:30, or 1:05:00 past an hour.
  def cardio_time(seconds)
    seconds < 3600 ? format("%<m>d:%<s>02d", m: seconds / 60, s: seconds % 60) : clock_duration(seconds)
  end

  def clock_time(time)
    l(time, format: :clock)
  end

  def day_badge(time)
    tag.span(l(time.to_date, format: :day_month), class: "chip chip-day")
  end

  # Where a day of the Home page's calendar leads: the workout logged on it, or that day's list in History
  # when there were several.
  def day_logs_path(logs, date)
    logs.one? ? workout_log_path(logs.first, from: "dashboard") : workout_logs_path(date: date.iso8601, from: "dashboard")
  end

  # The button that opens the "Add exercises" modal (shared/_exercise_picker), the one of that key if given.
  # On a workout's pages it asks first while the timer is paused (workout_logs/_timer_alert).
  def exercise_picker_button(css, key: nil, label: t("application_helper.add_exercise"))
    target = ["#exercise-picker", key].compact.join("-")
    tag.button safe_join([tag.i(class: "fa-solid fa-plus", aria: { hidden: true }), " #{label}"]),
               type: "button", class: "btn #{css}", data: { bs_toggle: "modal", bs_target: target, alert_when_paused: "add" }
  end

  def nav_link_to(label, path, active:)
    link_to label, path, class: class_names("nav-link", active:)
  end

  # The app's sections: label, path, Font Awesome icon, and whether the current page belongs to it.
  # The top navbar (tablet and desktop) ends with Exercises; the phone's bottom bar has no room for
  # it, so there Exercises is a link on the Home page and lights the Home tab.
  def nav_sections(phone: false)
    sections = [
      ["home", root_path, "house",
       controller_name == "pages" || todays_workout_page? || (phone && controller_name == "exercises")],
      ["splits", splits_path, "layer-group",
       controller_name.in?(%w[splits workout_days workout_exercises]) && !todays_workout_page?],
      ["history", workout_logs_path, "clock-rotate-left",
       controller_name.in?(%w[workout_logs workout_log_exercises workout_timers]) && !todays_workout_page?]
    ]
    sections << ["exercises", exercises_path, "dumbbell", controller_name == "exercises"] unless phone
    # Each row names its label by key (application_helper.nav.*), shown in the reader's language.
    sections.map { |key, *rest| [t("application_helper.nav.#{key}"), *rest] }
  end

  # Today's workout belongs to the Home tab, not Splits or History: a workout day or one of its
  # exercises opened on today's date, a workout started today off the split, and today's logged workout.
  def todays_workout_page?
    date =
      case "#{controller_name}##{action_name}"
      when "workout_days#show", "workout_exercises#show" then @date
      when "workout_logs#new" then Date.current
      when "workout_logs#show" then @workout_log.date
      end
    date == Date.current
  end

  # The short name of the page a signed-in user is on, shown in the top bar on a phone. A
  # "controller#action" key wins over the controller's own.
  PAGE_TITLES = {
    "pages" => "home", "splits#index" => "splits", "splits" => "split",
    "workout_days#show" => "workout", "workout_days" => "workout_day", "workout_exercises" => "exercise",
    "workout_logs#index" => "history", "workout_logs" => "workout", "workout_log_exercises" => "exercise",
    "workout_timers" => "timer", "exercises#index" => "exercises", "exercises" => "exercise",
    "admin/users" => "users", "admin/equipment_items" => "equipment", "admin/set_tags" => "set_tags",
    "users/registrations" => "account"
  }.freeze

  def page_title
    key = PAGE_TITLES["#{controller_path}##{action_name}"] || PAGE_TITLES[controller_path]
    t("application_helper.page_titles.#{key}") if key
  end

  # The browser tab's title: a page that names itself (an exercise, a workout) sets content_for(:title),
  # the rest use their PAGE_TITLES entry (the top bar keeps the short name).
  def document_title
    [content_for(:title).presence || (page_title if user_signed_in?), "FitnessApp"].compact.join(" · ")
  end

  # A date for lists and headings: "Wed 18 Nov", with the year ("Wed 18 Nov 2025") when it is not this year.
  def short_date(date)
    l(date, format: date.year == Date.current.year ? :short_day : :short_day_year)
  end
end
