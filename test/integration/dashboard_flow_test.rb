require "test_helper"

# The dashboard: calendar, this week, the Today box and the recent workouts.
class DashboardFlowTest < FlowTest
  test "the dashboard has no weekly summary or day list, and no totals boxes" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    push = split.workout_days.create!(day: "Push", weekday: 1)

    travel_to Time.zone.local(2026, 11, 16, 12) do
      get root_path
      assert_select ".stat-tile", 0
      # the week is the strip only; its totals are on the Month page
      assert_select ".week-overview, .week-summary, .week-overview-days", 0
      assert_select ".week .week-day", 7
      # nothing done yet: no counts on the workout's page
      get workout_day_path(push, date: Date.current)
      assert_select ".day-counts", 0

      log = push.workout_logs.create!(date: Date.current)
      bench = log.workout_log_exercises.create!(name: "Bench press")
      bench.workout_sets.create!(reps_completed: 8, weight_used: 60)
      bench.workout_sets.create!(reps_completed: 6, weight_used: 72.5)
      log.workout_log_exercises.create!(name: "Dips").workout_sets.create!(reps_completed: 12)
      # a session of last week is not part of this week
      push.workout_logs.create!(date: Date.new(2026, 11, 9)).workout_log_exercises.create!(name: "Old").workout_sets.create!(reps_completed: 5, weight_used: 200)

      get root_path
      assert_select ".week-overview, .week-summary, .week-overview-days", 0
      assert_select ".today", /Logged today · 2 exercises · 3 sets · top 72.5 kg/
      assert_select ".today .today-foot a.btn-primary.w-100[href=?]", workout_day_path(push, date: Date.current), text: "Continue"

      # the workout's own page says so at the top
      get workout_day_path(push, date: Date.current)
      assert_select ".card-header .day-counts", "· 2 exercises · 3 sets"
      # its exercises are listed in "In this workout"
      assert_select "#day-exercises .day-in-workout li", 2
    end
  end

  test "deleting a workout opened from the dashboard goes back to the dashboard" do
    sign_in @user
    push = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    log = push.workout_logs.create!(date: Date.new(2026, 11, 16))
    other = push.workout_logs.create!(date: Date.new(2026, 11, 9))

    get workout_log_path(log, from: "dashboard")
    assert_select "form[action=?] input[name=_method][value=delete]", workout_log_path(log, from: "dashboard")
    delete workout_log_path(log, from: "dashboard")
    assert_redirected_to root_path
    # the dashboard is the Home page now; an old link to it lands there
    get "/dashboard"
    assert_redirected_to root_path
    assert_not WorkoutLog.exists?(log.id)

    # from anywhere else it still goes to History
    delete workout_log_path(other)
    assert_redirected_to workout_logs_path
  end

  test "a recent workout is one link to its workout, with no panel" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    push = split.workout_days.create!(day: "Push", weekday: 1)
    log = push.workout_logs.create!(date: Date.new(2026, 11, 16), notes: "Felt strong")
    bench = log.workout_log_exercises.create!(name: "Bench press")
    bench.workout_sets.create!(reps_completed: 10, weight_used: 60)
    bench.workout_sets.create!(reps_completed: 5, weight_used: 80)
    log.workout_log_exercises.create!(name: "Cable fly")

    travel_to Time.zone.local(2026, 11, 16, 12) do
      get root_path
      row = ".recent-row"
      # the row is one link to the workout: name, date and sets, a chevron
      assert_select "#{row} a.recent-link[href=?]", workout_log_path(log, from: "dashboard"), 1
      assert_select "#{row} a.recent-link", /Push\s+Mon 16 Nov · 2 sets/
      assert_select "#{row} a.recent-link i.fa-chevron-right", 1
      # the active split's name says nothing there: no chip for it
      assert_select "#{row} .recent-link .chip", 0
      # no panel, no nested folds, no button
      assert_select "#{row} [data-bs-toggle], #{row} .collapse, #{row} .lift-pill, #{row} button", 0
      assert_select "#{row}", text: /Felt strong|Cable fly|Open workout/, count: 0
    end
  end

  test "the dashboard shows the month, this week, today's workout and last time's heaviest sets" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    push = split.workout_days.create!(day: "Push", weekday: 1)
    split.workout_days.create!(day: "Pull", weekday: 3)

    # Monday 16 November 2026
    travel_to Time.zone.local(2026, 11, 16, 12) do
      get root_path
      assert_select "a[href=?]", new_split_path, count: 0

      # the month, Sunday first, with this week's row and today marked
      assert_select ".calendar-card h2", "November 2026"
      assert_select ".calendar-week:not(.calendar-head)", 5
      assert_select ".calendar-week.is-current-week", 1
      assert_equal %w[15 16 17 18 19 20 21], css_select(".is-current-week .calendar-day").map(&:text)
      assert_select ".calendar-day.is-today", text: "16", count: 1
      assert_select ".calendar-day.is-outside", 5
      # nothing is logged yet, so no day is highlighted, whatever the split plans
      assert_select ".calendar-day.has-workout", 0
      assert_select ".calendar a", 0

      # the active split's week, with today ringed
      assert_select ".week .week-day.is-today", 1
      assert_select ".week .week-day.is-today.is-set .week-label", "Push"

      # today's workout, nothing logged before
      assert_select ".today h1.today-title", "Push day"
      assert_select ".today .today-date", "Mon 16 Nov"
      assert_select ".page-header", 0 # the Today card is the page heading
      assert_select ".today .eyebrow", false
      assert_select ".today-title", "Push day"
      # nothing is logged yet, so the button starts the workout by opening its day, on today's date
      assert_select ".today .today-foot a.btn.btn-primary.w-100[href=?]", workout_day_path(push, date: Date.current), text: "Start workout"
      assert_select ".today .today-header a", 0
      assert_equal 0, WorkoutLog.count
      assert_select ".today", /not logged a Push session before today/
      assert_select ".last-lifts", 0

      # last week's session: the heaviest set of each exercise, most reps between equal weights
      last = push.workout_logs.create!(date: Date.new(2026, 11, 9))
      bench = last.workout_log_exercises.create!(exercise: @bench, name: "Bench press")
      bench.workout_sets.create!(reps_completed: 10, weight_used: 60)
      bench.workout_sets.create!(reps_completed: 5, weight_used: 80)
      bench.workout_sets.create!(reps_completed: 6, weight_used: 80)
      dips = last.workout_log_exercises.create!(name: "Dips")
      dips.workout_sets.create!(reps_completed: 12)
      dips.workout_sets.create!(reps_completed: 15)
      older = push.workout_logs.create!(date: Date.new(2026, 11, 2))
      older.workout_log_exercises.create!(name: "Old lift").workout_sets.create!(reps_completed: 1, weight_used: 200)
      # today's own sets are not "last time"
      push.workout_logs.create!(date: Date.current).workout_log_exercises.create!(name: "Today lift")

      get root_path
      assert_select ".today-last a[href=?]", workout_log_path(last, from: "dashboard"), text: "Mon 9 Nov"
      # only the date: no counts and no source, the card has them
      assert_select ".today-last", /\ALast time · Mon 9 Nov\z/
      assert_select ".today-last .last-counts, .today-last .last-source", 0
      assert_equal ["Bench press", "Dips"], css_select(".last-lifts .row-title").map(&:text)
      # last time's exercises start closed behind "Show exercises"
      assert_select ".today .toggle-days[data-bs-target='#last-lifts-list'][aria-expanded=false]", text: /Show exercises/
      assert_select "#last-lifts-list.collapse:not(.show) .last-lifts", 1
      assert_equal ["80 kg × 6 reps", "Bodyweight × 15 reps"], css_select(".last-lifts .top-set").map { |n| n.text.squish }

      # the calendar highlights exactly the days a workout was logged on (the 2nd, the 9th and today),
      # and each is a link to what was recorded that day
      assert_equal %w[2 9 16], css_select(".calendar-day.has-workout").map(&:text)
      assert_select "a.calendar-day.has-workout[href=?]", workout_log_path(last, from: "dashboard"), text: "9"
      # a table of cells, not a grid (which promises arrow-key moves); a logged day's link sits inside its cell
      assert_select ".calendar[role=table] [role=row] [role=cell] > a.calendar-day.has-workout", 3
      assert_select ".calendar[role=grid], .calendar [role=gridcell], .calendar a[role]", 0
      assert_select "a.calendar-day.has-workout[href=?]", workout_log_path(older, from: "dashboard"), text: "2"
      assert_select "a.calendar-day.has-workout.is-today[aria-current=date]", text: "16"
      assert_select "a.calendar-day[aria-label=?]", "Monday, November 9: Push workout"
      # a planned day with nothing logged (Wednesday the 18th is a Pull day) is plain text
      assert_select "span.calendar-day:not(.has-workout)", text: "18"
      # opening one shows the workout and its exercises, and goes back to the dashboard
      get workout_log_path(last, from: "dashboard")
      assert_select "h1", "Push workout"
      assert_equal ["Bench press", "Dips"], css_select("[data-controller=sortable] .row-title").map(&:text)
      assert_select ".back-link[href=?]", root_path, count: 1

      # a day with two workouts (the second from another split) opens that day's list, which leads to each of them
      pull_day = @user.splits.create!(name: "Other").workout_days.create!(day: "Pull", weekday: 1)
      pull_log = pull_day.workout_logs.create!(date: Date.new(2026, 11, 9))
      someone_else = @admin.splits.create!(name: "Theirs").workout_days.create!(day: "Legs", weekday: 1)
      someone_else.workout_logs.create!(date: Date.new(2026, 11, 10))
      get root_path
      assert_equal %w[2 9 16], css_select(".calendar-day.has-workout").map(&:text)
      assert_select "a.calendar-day[href=?]", workout_logs_path(date: "2026-11-09", from: "dashboard"), text: "9"
      assert_select "a.calendar-day[aria-label=?]", "Monday, November 9: Push and Pull workouts"
      get workout_logs_path(date: "2026-11-09", from: "dashboard")
      assert_select "h1", "Workouts on Mon 9 Nov"
      assert_select ".back-link[href=?]", root_path, count: 1
      assert_select "table.app-table tbody tr", 2
      assert_select "a[href=?]", workout_log_path(pull_log, from: "dashboard")
      assert_select "a[href=?]", workout_log_path(last, from: "dashboard")
      # reached without the dashboard it goes back to the history; a day with nothing, or a bad date, is handled
      get workout_logs_path(date: "2026-11-09")
      assert_select ".back-link[href=?]", workout_logs_path, count: 1
      get workout_logs_path(date: "2026-11-10")
      assert_select ".empty-state", /No workouts were logged on this day/
      get workout_logs_path(date: "not-a-date")
      assert_redirected_to workout_logs_path
      pull_log.destroy!
      get root_path

      # the ring is around the split only; today's exercises are in their own box above it
      assert_select ".split-card.is-active", 0 # no active ring on Home
      assert_select ".split-card .week", 1
      assert_select ".split-card .today, .split-card .last-lifts", 0
      assert_select ".card.today:has(+ .split-card) .last-lifts", 1

      # opened from the dashboard, last time's workout goes back to the dashboard
      get workout_log_path(last, from: "dashboard")
      assert_select ".back-link[href=?]", root_path, count: 1
      get workout_log_path(last)
      assert_select ".back-link[href=?]", workout_day_path(push, date: last.date), count: 1
    end

    # after changing split, last time is still found: Lower is the same workout as Legs,
    # and the latest session counts whichever split it was done in
    travel_to Time.zone.local(2026, 11, 20, 12) do
      legs = split.workout_days.create!(day: "Legs", weekday: 4)
      legs_log = legs.workout_logs.create!(date: Date.new(2026, 11, 19))
      legs_log.workout_log_exercises.create!(exercise: @squat, name: "Squat").workout_sets.create!(reps_completed: 5, weight_used: 100)
      upper_lower = @user.splits.create!(name: "Upper lower")
      upper_lower.workout_days.create!(day: "Lower", weekday: 5)
      someone_else = @admin.splits.create!(name: "Theirs").workout_days.create!(day: "Lower", weekday: 4)
      someone_else.workout_logs.create!(date: Date.new(2026, 11, 19)).workout_log_exercises.create!(name: "Not mine")
      patch activate_split_path(upper_lower)

      get root_path
      assert_select ".today-title", "Lower day"
      assert_select ".today-last a[href=?]", workout_log_path(legs_log, from: "dashboard"), text: "Thu 19 Nov"
      assert_select ".today-last .last-source", 0
      assert_equal ["Squat"], css_select(".last-lifts .row-title").map(&:text)
      assert_equal ["100 kg × 5 reps"], css_select(".last-lifts .top-set").map { |n| n.text.squish }
    end

    # Tuesday: nothing planned
    travel_to Time.zone.local(2026, 11, 17, 12) do
      logs_before = WorkoutLog.count
      get root_path
      assert_select ".today-title", "Rest day"
      assert_select ".today", /No workout is planned for Tuesday/
      # a rest day can still start any workout of the split: its pop-up opens that workout day
      User.find(@user.id).current_split.workout_days.each do |day|
        assert_select ".today-start button", text: day.day
        assert_select ".modal a[href=?]", workout_day_path(day, date: Date.current), text: "Train as extra"
      end
      assert_equal logs_before, WorkoutLog.count, "starting a workout logs nothing until an exercise is added"
      assert_select ".week .week-day.is-today.is-set", 0
      assert_select ".week .week-day.is-today", 1
    end
  end

  test "Recent workouts list at most three, leave out an empty workout, and are not there without any" do
    sign_in @user
    day = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    get root_path
    assert_select ".recent-list", 0
    assert_select "h2", text: "Recent workouts", count: 0

    (1..4).each do |n|
      day.workout_logs.create!(date: Date.current - n).workout_log_exercises.create!(name: "Bench").workout_sets.create!(reps_completed: 8)
    end
    # a timer-only workout, the newest of all, is left out
    WorkoutLog.create!(user: @user, workout_day: day, date: Date.current, started_at: Time.current)
    get root_path
    assert_select ".recent-row", 3
    assert_equal [1, 2, 3].map { |n| ApplicationController.helpers.short_date(Date.current - n) },
                 css_select(".recent-row .text-muted").map { |n| n.text.split(" · ").first }
    assert_select ".recent-row", text: /Timer only/, count: 0
  end

  test "with no split Home has only the way to create one: no calendar, no recent workouts" do
    sign_in @user
    get root_path
    assert_select "h1", /\w+, \w+ \d+/
    assert_select "a[href=?]", new_split_path, text: "Create your first split"
    assert_select ".calendar-card, .calendar-legend, .recent-list, .empty-state p", text: /No workouts logged yet/, count: 0
    assert_select ".calendar-card", 0
    assert_select "h2", text: "Recent workouts", count: 0
  end

  test "a workout logged in a split that was deleted is still last time's workout" do
    sign_in @user
    old_split = @user.splits.create!(name: "Old split")
    push = old_split.workout_days.create!(day: "Push", weekday: 1)
    planned = push.workout_exercises.create!(exercise: @bench)

    # Monday 16 November 2026: train Push
    travel_to Time.zone.local(2026, 11, 16, 12) do
      post workout_exercise_workout_sets_path(planned), params: { workout_set: { reps_completed: 8, weight_used: 60 } }
    end
    log = @user.workout_logs.sole

    # change split and delete the old one: the record stays
    new_split = @user.splits.create!(name: "New split")
    new_split.workout_days.create!(day: "Push", weekday: 2)
    delete split_path(old_split)
    assert_equal [log], @user.workout_logs.to_a

    # Tuesday: Push again, in the new split
    travel_to Time.zone.local(2026, 11, 17, 12) do
      get root_path
      assert_select ".today-title", "Push day"
      assert_select ".today-last a[href=?]", workout_log_path(log, from: "dashboard"), text: "Mon 16 Nov"
      assert_select ".today-last .last-source", 0
      assert_equal ["Bench press"], css_select(".last-lifts .row-title").map(&:text)
      assert_equal ["60 kg × 8 reps"], css_select(".last-lifts .top-set").map { |n| n.text.squish }

      # the old workout still opens, can still be edited, and is listed in the history
      get workout_log_path(log)
      assert_select "h1", "Push workout"
      assert_select ".back-link[href=?]", workout_logs_path
      entry = log.workout_log_exercises.sole
      post workout_log_exercise_workout_sets_path(entry), params: { workout_set: { reps_completed: 6, weight_used: 65 } }
      assert_equal 2, entry.workout_sets.count
      get workout_log_exercise_path(entry)
      assert_response :success
      get workout_logs_path
      assert_select "td", text: "Push"
    end
  end

  test "today follows the time zone the browser reports" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    split.workout_days.create!(day: "Push", weekday: 1)
    planned = split.workout_days.first.workout_exercises.create!(exercise: @bench, name: "Bench press")

    # 01:00 UTC on Tuesday 1 December is still Monday 30 November in São Paulo and already Tuesday in Tokyo
    travel_to Time.utc(2026, 12, 1, 1) do
      get root_path
      assert_select "body[data-time-zone=?]", "Etc/UTC"
      assert_select ".calendar-card h2", "December 2026"
      assert_select ".today-title", "Rest day"

      cookies[:time_zone] = "America/Sao_Paulo"
      get root_path
      assert_select "body[data-time-zone=?][data-reloadable=true]", "America/Sao_Paulo"
      assert_select ".calendar-card h2", "November 2026"
      assert_select ".calendar-day.is-today", text: "30"
      assert_select ".today-date", "Mon 30 Nov"
      assert_select ".today-title", "Push day"

      # sets are logged under the user's own date too
      post workout_exercise_workout_sets_path(planned), params: { workout_set: { reps_completed: 8, weight_used: 60 } }
      assert_equal Date.new(2026, 11, 30), @user.workout_logs.last.date

      cookies[:time_zone] = "Asia/Tokyo"
      get root_path
      assert_select ".calendar-card h2", "December 2026"
      assert_select ".today-title", "Rest day"

      # the reported zone is remembered on the user
      assert_equal "Asia/Tokyo", @user.reload.time_zone

      # a zone the server does not know falls back to the last one it did know
      cookies[:time_zone] = "Not/AZone"
      get root_path
      assert_select "body[data-time-zone=?]", "Asia/Tokyo"
      assert_equal "Asia/Tokyo", @user.reload.time_zone

      # a browser that has not reported a zone yet (new session, no JavaScript) starts in the saved one
      cookies.delete :time_zone
      @user.update_column(:time_zone, "America/Sao_Paulo")
      get root_path
      assert_select "body[data-time-zone=?]", "America/Sao_Paulo"
      assert_select ".today-title", "Push day"
    end
  end

  test "once today's workout has sets the dashboard shows them, with last time as a link" do
    sign_in @user
    split = @user.splits.create!(name: "Upper lower")
    upper = split.workout_days.create!(day: "Upper", weekday: 1)
    planned = upper.workout_exercises.create!(exercise: @bench)

    # Monday 16 November 2026
    travel_to Time.zone.local(2026, 11, 16, 12) do
      last = upper.workout_logs.create!(date: Date.new(2026, 11, 15))
      last.workout_log_exercises.create!(name: "Old lift").workout_sets.create!(reps_completed: 6, weight_used: 80)

      get root_path
      assert_equal ["Old lift"], css_select(".last-lifts .row-title").map(&:text)
      assert_select ".today-lifts", 0

      post workout_exercise_workout_sets_path(planned), params: { workout_set: { reps_completed: 8, weight_used: 60 } }
      post workout_exercise_workout_sets_path(planned), params: { workout_set: { reps_completed: 5, weight_used: 70 } }
      today = @user.workout_logs.find_by!(date: Date.current)
      # an exercise opened today without a set yet is not listed
      today.workout_log_exercises.create!(name: "No sets yet")

      get root_path
      assert_select ".today-done a[href=?]", workout_log_path(today, from: "dashboard"), text: "2 sets"
      assert_equal ["Bench press"], css_select(".today-lifts .row-title").map(&:text)
      assert_equal ["70 kg × 5 reps"], css_select(".today-lifts .top-set").map { |n| n.text.squish }
      assert_select ".today .toggle-days[data-bs-target='#today-lifts-list'][aria-expanded=false]", text: /Show exercises/
      assert_select "#today-lifts-list.collapse:not(.show) .today-lifts", 1
      # last time is still one tap away, but its sets no longer stand in for today's
      assert_select ".last-lifts", 0
      assert_select ".today-previous a[href=?]", workout_log_path(last, from: "dashboard"), text: "Sun 15 Nov"
    end
  end

  test "the calendar's month name folds it, and Month opens the month's totals, splits and exercises" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    push = split.workout_days.create!(day: "Push", weekday: 1)

    travel_to Time.zone.local(2026, 11, 16, 12) do
      get root_path
      assert_select ".calendar-card h2 button.calendar-toggle[data-bs-target='#calendar-body'][aria-expanded=false]", "November 2026"
      assert_select ".calendar-card #calendar-body.collapse:not(.show) .calendar", 1
      assert_select ".calendar-card a[href=?]", dashboard_month_path, text: "Month"

      get dashboard_month_path
      assert_response :success
      assert_select ".empty-state", /No workouts logged this month/

      log = push.workout_logs.create!(date: Date.current)
      bench = log.workout_log_exercises.create!(name: "Bench press")
      bench.workout_sets.create!(reps_completed: 8, weight_used: 60)
      bench.workout_sets.create!(reps_completed: 6, weight_used: 72.5)
      # October is not part of November
      push.workout_logs.create!(date: Date.new(2026, 10, 26)).workout_log_exercises.create!(name: "Old").workout_sets.create!(reps_completed: 5, weight_used: 200)

      get dashboard_month_path
      assert_select "h1", "November 2026"
      assert_equal ["1", "1", "2", "72.5 kg"], css_select(".week-summary dd").map { |n| n.text.squish }
      assert_select ".month-list li", text: /PPL\s+1 workout · 2 sets/
      assert_select ".month-list li", text: /Bench press\s+2 sets · 72.5 kg/
      assert_select ".month-list li", text: /Old/, count: 0
      # the calendar is there without its fold, and the logged day links to its workout
      assert_select ".calendar-toggle", 0
      assert_select "a.calendar-day.has-workout", text: "16"
      assert_select ".nav-link.active", text: "Home"
    end
  end

  test "the Month page goes back to earlier months, never past this one" do
    sign_in @user
    push = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    push.workout_logs.create!(date: Date.new(2026, 10, 26)).workout_log_exercises.create!(name: "Squat").workout_sets.create!(reps_completed: 5, weight_used: 140)
    push.workout_logs.create!(date: Date.new(2026, 11, 16)).workout_log_exercises.create!(name: "Bench press").workout_sets.create!(reps_completed: 8, weight_used: 60)

    travel_to Time.zone.local(2026, 11, 18, 12) do
      get dashboard_month_path
      assert_select "h1", "November 2026"
      assert_select "a[rel=prev][href=?][aria-label=?]", dashboard_month_path(date: "2026-10-01"), "October 2026"
      assert_select "a[rel=next]", 0

      get dashboard_month_path(date: "2026-10-01")
      assert_select "h1", "October 2026"
      assert_select ".month-list li", text: /Squat\s+1 set · 140 kg/
      assert_select ".month-list li", text: /Bench press/, count: 0
      # October's calendar: its logged day links, November's days are outside it, and no day is today
      assert_select ".calendar[aria-label=?]", "October 2026"
      assert_select "a.calendar-day.has-workout:not(.is-outside)", text: "26"
      assert_select ".calendar-day.is-today", 0
      assert_select "a[rel=prev][href=?]", dashboard_month_path(date: "2026-09-01")
      assert_select "a[rel=next][href=?][aria-label=?]", dashboard_month_path(date: "2026-11-01"), "November 2026"

      get dashboard_month_path(date: "2026-09-01")
      assert_select "h1", "September 2026"
      assert_select ".empty-state", /No workouts logged this month/

      # a later month, or a date that does not parse, is this month
      [dashboard_month_path(date: "2027-01-01"), dashboard_month_path(date: "nope")].each do |path|
        get path
        assert_select "h1", "November 2026"
        assert_select "a[rel=next]", 0
      end
    end
  end

  test "the calendar and the week strip fill a planned day, dot a missed one and ring one off the plan" do
    sign_in @user
    split = @user.splits.create!(name: "PPL")
    push = split.workout_days.create!(day: "Push", weekday: 1)
    pull = split.workout_days.create!(day: "Pull", weekday: 3)
    legs = split.workout_days.create!(day: "Legs", weekday: 5)

    # Friday 20 November 2026
    travel_to Time.zone.local(2026, 11, 20, 12) do
      push.workout_logs.create!(date: Date.new(2026, 11, 16)).workout_log_exercises.create!(name: "Bench").workout_sets.create!(reps_completed: 8)
      legs.workout_logs.create!(date: Date.new(2026, 11, 20)) # opened, nothing in it
      @user.workout_logs.create!(workout: "Pull", date: Date.new(2026, 11, 17)).workout_log_exercises.create!(name: "Row")

      get root_path
      # the 16th was a planned day and trained: filled, and a link
      assert_select "a.calendar-day.is-planned.has-workout", text: "16"
      # the 18th was planned and passed with nothing logged: dotted, and a link to add the workout late
      assert_select "a.calendar-day.is-missed[href=?][title=?]", workout_day_path(pull, date: "2026-11-18"),
                    "Wednesday, November 18: Pull missed. Add it.", text: "18"
      # every day has a tooltip: what was trained, what is planned, or just the date
      assert_select "a.calendar-day.is-planned[title=?]", "Monday, November 16: Push workout", text: "16"
      assert_select "span.calendar-day.is-planned[title=?]", "Friday, November 20: Legs planned", text: "20"
      assert_select "span.calendar-day[title=?]", "Thursday, November 19", text: "19"
      # the 17th was trained off the plan: a light ring, and a link
      assert_select "a.calendar-day.is-extra.has-workout", text: "17"
      # today (Friday, planned, nothing in it yet) is filled with its ring, and not a link
      assert_select "span.calendar-day.is-today.is-planned", text: "20"
      assert_select "a.calendar-day", text: "20", count: 0
      # a day to come that the plan has is filled too; a day off the plan with nothing is plain
      assert_select "span.calendar-day.is-planned", text: "27"
      assert_select ".calendar-day.is-planned, .calendar-day.is-missed, .calendar-day.is-extra", text: "19", count: 0

      # the same on the week strip: Monday filled, Wednesday dotted, Tuesday a light ring
      assert_select ".week .week-day.is-missed", 1
      assert_select ".week .week-day.is-missed .week-label", "Pull"
      assert_select ".week a.week-day.is-missed[title=?]", "Wednesday: Pull, missed. Add it."
      assert_select ".week a.week-day.is-extra[title=?][href=?]", "Tuesday: Pull, trained off the plan",
                    workout_log_path(@user.workout_logs.find_by(date: Date.new(2026, 11, 17)), from: "dashboard")

      # clicking the missed day opens that workout on that date, and the first exercise logs it there
      get workout_day_path(pull, date: "2026-11-18")
      assert_select "p.text-muted", /Wednesday, November 18/
      assert_nil @user.workout_logs.find_by(date: "2026-11-18")
      post workout_day_workout_log_exercises_path(pull, date: "2026-11-18"), params: { exercise_ids: [@bench.id] }
      assert @user.workout_logs.exists?(workout: "Pull", date: "2026-11-18")
      get root_path
      assert_select "a.calendar-day.is-planned.has-workout", text: "18"
      assert_select ".week .week-day.is-extra", 1
      assert_select ".week .week-day.is-set.is-today", 1
      assert_select ".week-overview", 0

      # the split page shows only the plan
      get split_path(split)
      assert_select ".week .week-day.is-missed, .week .week-day.is-extra", 0
      assert_select ".week .week-day.is-set", 3
    end
  end

  test "a recent workout of another split than the active one shows that split's chip" do
    sign_in @user
    @user.splits.create!(name: "PPL")
    other = @user.splits.create!(name: "Upper Lower").workout_days.create!(day: "Upper", weekday: 2)
    other.workout_logs.create!(date: Date.current).workout_log_exercises.create!(name: "Row").workout_sets.create!(reps_completed: 8)
    get root_path
    assert_select ".recent-row .recent-link .chip[title=?]", "Upper Lower", text: "Upper Lower"
    # it stands out: the solid split chip, with the Splits icon, and says so to a screen reader
    assert_select ".recent-link .chip.chip-split[aria-label=?] i.fa-layer-group[aria-hidden=true]", "From another split: Upper Lower"

    # History marks it the same way, while a workout of the active split keeps the plain chip there
    ppl = @user.splits.find_by!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    ppl.workout_logs.create!(date: Date.current - 1).workout_log_exercises.create!(name: "Bench").workout_sets.create!(reps_completed: 8)
    get workout_logs_path
    assert_select ".history-line .chip.chip-split[title=?] i.fa-layer-group", "Upper Lower"
    assert_select ".history-line .chip:not(.chip-split)", text: "PPL"
  end

  test "a long split name is cut by its chip and carries the full name in a title" do
    sign_in @user
    name = "A very long split name that goes on and on and on and on ok"
    @user.splits.create!(name: "Main") # the active split, whose chip Recent workouts leave out
    day = @user.splits.create!(name: name).workout_days.create!(day: "Push", weekday: 1)
    log = day.workout_logs.create!(date: Date.current)
    log.workout_log_exercises.create!(name: "Bench press").workout_sets.create!(reps_completed: 8)
    get root_path
    assert_select ".recent-chips .chip[title=?]", name
    get workout_logs_path
    assert_select ".history-line .chip[title=?]", name
  end

  test "the Home page keeps its scroll when a move brings it back" do
    sign_in @user
    get root_path
    # Move a workout and Back to the plan return to "/" (redirect_back): replaced in place, scroll kept
    assert_select "meta[name='turbo-refresh-method'][content='replace']"
    assert_select "meta[name='turbo-refresh-scroll'][content='preserve']"
  end

  test "from desktop width the calendar's name is a plain heading; only the phone's is a fold button" do
    sign_in @user
    @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    travel_to Time.zone.local(2026, 11, 16, 12) do
      get root_path
      # the phone's: folds the calendar, hidden from desktop width
      assert_select ".calendar-card h2.d-lg-none button.calendar-toggle[data-bs-target='#calendar-body'][aria-expanded=false]", "November 2026"
      # desktop width's: the calendar is always open there, so it is a heading with nothing to fold
      assert_select ".calendar-card h2.d-none.d-lg-block", "November 2026"
      assert_select ".calendar-card h2.d-lg-block button", 0
      assert_select ".calendar-card h2", 2

      # the Month page has only the calendar's plain heading
      get dashboard_month_path
      assert_select ".calendar-card h2", 1
      assert_select ".calendar-card .calendar-toggle", 0
    end
  end

  # Old weeks are judged by the plan they had: its split, its weekdays and that week's moves, kept
  # as a history of the plan (owner, 2026-12-09); today and the days to come follow the plan now.
  test "past days are planned or missed by the plan of that time, not by today's" do
    split = nil
    pull = nil
    travel_to Time.zone.local(2026, 11, 1, 12) do # Sunday
      split = @user.splits.create!(name: "PPL")
      split.workout_days.create!(day: "Push", weekday: 1)
      pull = split.workout_days.create!(day: "Pull", weekday: 3)
      split.workout_days.create!(day: "Legs", weekday: 5)
    end
    travel_to Time.zone.local(2026, 11, 16, 12) do
      split.workout_days.find_by!(day: "Push").workout_logs.create!(date: Date.new(2026, 11, 2)).workout_log_exercises.create!(name: "Bench")
      # that week only, Pull went to Tuesday
      split.move_for_week!(pull, 2, Date.current)
    end
    # from the 25th, Pull is on Thursdays
    travel_to(Time.zone.local(2026, 11, 25, 12)) { pull.update!(weekday: 4) }

    travel_to Time.zone.local(2026, 12, 3, 12) do # Thursday
      # Legs is taken off the plan, then another split becomes the plan
      split.workout_days.find_by!(day: "Legs").destroy!
      other = @user.splits.create!(name: "Upper Lower")
      other.workout_days.create!(day: "Upper", weekday: 5)
      @user.update!(active_split: other)

      sign_in @user
      get dashboard_month_path(date: "2026-11-01")
      # before the 25th Pull was on Wednesdays: the 11th is missed, the 12th was never planned
      assert_select "a.calendar-day.is-missed", text: "11"
      assert_select ".calendar-day.is-missed, .calendar-day.is-planned", text: "12", count: 0
      # the week it was moved to Tuesday: the 17th is missed, the 18th was not planned
      assert_select "a.calendar-day.is-missed", text: "17"
      assert_select ".calendar-day.is-missed", text: "18", count: 0
      # from the 25th Pull was on Thursdays
      assert_select "a.calendar-day.is-missed", text: "26"
      assert_select ".calendar-day.is-missed", text: "25", count: 0
      # Mondays were Push all along
      assert_select "a.calendar-day.is-missed", text: "9"
      # Legs was deleted since: its Fridays are not missed, and nothing links to it
      assert_select ".calendar-day.is-missed", text: "13", count: 0

      # today and the days to come follow the plan now: Upper on Fridays, nothing on Thursdays
      get root_path
      assert_select "span.calendar-day.is-planned", text: "4"
      assert_select ".calendar-day.is-planned, .calendar-day.is-missed", text: "10", count: 0
    end
  end
end
