require "test_helper"

# The rest timer between sets: Start rest after a set, Stop before the next one, and the rest is saved
# straight away on the set it followed (owner, 2026-12-08). It sits in the exercise card's header beside
# "Today", and a tap redraws only the timer (a Turbo Stream), so Add set keeps what was typed. Earlier days
# have no timer and no rest in Add set: a set's rest is corrected in its Edit.
class RestTimerFlowTest < FlowTest
  STREAM = { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" }.freeze

  setup do
    split = @user.splits.create!(name: "PPL")
    @day = split.workout_days.create!(day: "Push", weekday: Date.current.wday)
    @planned = @day.workout_exercises.create!(exercise: @bench)
    sign_in @user
  end

  test "Start rest, then Stop, and the rest is saved on the set just done, with no next set needed" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last

    travel_to Time.current.change(usec: 0) do
      post workout_log_exercise_rest_path(entry, workout_exercise_id: @planned.id, date: Date.current)
      assert_redirected_to workout_exercise_path(@planned, date: Date.current)
      travel 135.seconds
      patch workout_log_exercise_rest_path(entry, workout_exercise_id: @planned.id, date: Date.current)
    end

    first = entry.workout_sets.sole
    assert_equal [135, false], [first.rest_seconds, first.rest_approx]
    assert_nil entry.reload.rest_started_at
    # the timer is done: the next set has no rest unless the timer runs again
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 7 } }
    assert_equal [135, nil], entry.workout_sets.order(:set_number).pluck(:rest_seconds)
  end

  test "Add set while a rest runs ends it on the set before, never on the new one" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    travel_to Time.current.change(usec: 0) do
      post workout_log_exercise_rest_path(entry)
      travel 90.seconds
      post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 7 } }
    end
    assert_equal [90, nil], entry.workout_sets.order(:set_number).pluck(:rest_seconds)
    assert_not entry.reload.rest_running?
  end

  test "a tap on Start or Stop redraws only the timer, and Stop the set that took the rest" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    set = entry.workout_sets.sole
    rest_path = workout_log_exercise_rest_path(entry, workout_exercise_id: @planned.id, date: Date.current)

    travel_to Time.current.change(usec: 0) do
      post rest_path, headers: STREAM
      assert_response :success
      assert_equal "text/vnd.turbo-stream.html", response.media_type
      assert_select "turbo-stream[action=replace][target=?]", "rest_timer_workout_log_exercise_#{entry.id}", 1
      assert_select "turbo-stream template [data-rest-running][data-rest-started=?]", Time.current.iso8601
      assert_select "turbo-stream template form[action=?] input[name=_method][value=patch]", rest_path
      assert_select "turbo-stream[target=?]", "workout_set_#{set.id}", 0

      travel 75.seconds
      patch rest_path, headers: STREAM
      assert_response :success
      assert_select "turbo-stream[action=replace][target=?] template form[action=?]", "rest_timer_workout_log_exercise_#{entry.id}", rest_path, text: /Start rest/
      assert_select "turbo-stream[action=replace][target=?] template tr.set-row td.set-rest", "workout_set_#{set.id}", "1:15"
    end

    post rest_path, headers: STREAM
    delete rest_path, headers: STREAM
    assert_select "turbo-stream[target=?] template form[action=?]", "rest_timer_workout_log_exercise_#{entry.id}", rest_path, text: /Start rest/
    assert_equal 75, set.reload.rest_seconds
  end

  test "No rest throws the running timer away: the next set saves no rest" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    post workout_log_exercise_rest_path(entry)
    assert_redirected_to workout_log_exercise_path(entry)
    travel 90.seconds do
      delete workout_log_exercise_rest_path(entry)
      post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 7 } }
    end
    assert_nil entry.workout_sets.order(:set_number).last.rest_seconds
  end

  test "Start rest shows after a set on today's workout, in the card's header, the clock and Stop while it runs" do
    today = Date.current
    get workout_exercise_path(@planned, date: today)
    assert_select ".rest-timer", 0 # no set yet: nothing to rest from

    post workout_exercise_workout_sets_path(@planned, date: today), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    rest_path = workout_log_exercise_rest_path(entry, workout_exercise_id: @planned.id, date: today)
    get workout_exercise_path(@planned, date: today)
    # beside "Today" in the card's header (owner, 2026-12-08); Add set is Weight × Reps alone
    assert_select ".card-header h2 + #rest_timer_workout_log_exercise_#{entry.id} .rest-timer form[action=?]", rest_path, text: /Start rest/
    assert_select ".card-header .rest-timer .rest-title", "Rest"
    assert_select ".card-footer .rest-timer", 0
    # Add set knows its timer, and asks only once the timer box says it runs (rest_alert_controller.js)
    assert_select ".set-form[data-rest-url=?]", workout_log_exercise_rest_path(entry)

    travel_to Time.current.change(usec: 0) do
      post rest_path
      get workout_exercise_path(@planned, date: today)
      assert_select ".rest-timer [data-controller=timer][data-timer-start-value=?]", Time.current.iso8601
      assert_select ".rest-timer form[action=?] input[name=_method][value=patch]", rest_path
      assert_select ".rest-timer", text: /Start rest/, count: 0
      assert_select ".rest-timer[data-rest-running=?][data-rest-started=?]", workout_log_exercise_rest_path(entry), Time.current.iso8601
      assert_select ".rest-clock[data-timer-format-value=short]", text: "0:00"
      assert_select "[data-controller=rest-alert]", 1

      travel 135.seconds
      get workout_exercise_path(@planned, date: today)
      assert_select ".rest-clock[data-timer-format-value=short]", text: "2:15"
      patch rest_path
      get workout_exercise_path(@planned, date: today)
      # stopped, the rest is in the set's row and the timer is ready again
      assert_select "tr.set-row td.set-rest", "2:15"
      assert_select ".rest-timer form[action=?]", rest_path, text: /Start rest/
      assert_select ".rest-timer [data-controller=timer]", 0
    end

    # No rest: back to Start rest
    delete rest_path
    get workout_exercise_path(@planned, date: today)
    assert_select ".rest-timer form[action=?]", rest_path, text: /Start rest/

    # an exercise of today's logged workout has its own page, with Start rest
    get workout_log_exercise_path(entry)
    assert_select ".rest-timer form[action=?]", workout_log_exercise_rest_path(entry), text: /Start rest/
  end

  test "an earlier day has no rest timer" do
    yesterday = Date.current - 1
    @day.update!(weekday: yesterday.wday)
    post workout_exercise_workout_sets_path(@planned, date: yesterday), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    get workout_exercise_path(@planned, date: yesterday)
    assert_select ".order-badge", "1"
    assert_select ".rest-timer", 0
    get workout_log_exercise_path(entry)
    assert_select ".rest-timer", 0
  end

  test "an earlier day's Add set has no rest: a past set's rest is typed in its Edit, and shows as about" do
    yesterday = Date.current - 1
    @day.update!(weekday: yesterday.wday)
    get workout_exercise_path(@planned, date: yesterday)
    assert_select ".set-form select[name=?]", "workout_set[rest_minutes]", 0
    # the old picker's minutes, sent anyway, are not taken
    post workout_exercise_workout_sets_path(@planned, date: yesterday), params: { workout_set: { weight_used: 80, reps_completed: 8, rest_minutes: "3" } }
    first = @user.workout_log_exercises.last.workout_sets.sole
    assert_nil first.rest_seconds

    # a rest typed in whole minutes shows in its column of the set's row, on the exercise page, planned or logged
    first.update!(rest_seconds: 180, rest_approx: true)
    get workout_exercise_path(@planned, date: yesterday)
    assert_select "tr.set-row td.set-rest", "~3:00"
    get workout_log_exercise_path(first.workout_log_exercise)
    assert_select "tr.set-row td.set-rest", "~3:00"
    assert_select ".set-form select[name=?]", "workout_set[rest_minutes]", 0
  end

  test "a measured rest shows to the second" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    entry.workout_sets.create!(weight_used: 80, reps_completed: 7, rest_seconds: 135)
    get workout_exercise_path(@planned, date: Date.current)
    assert_select "tr.set-row td.set-rest", "2:15"
  end

  test "a set's Edit changes its rest in one box, 00:00, and an about rest stays about while its seconds are 00" do
    post workout_exercise_workout_sets_path(@planned, date: Date.current), params: { workout_set: { weight_used: 80, reps_completed: 8 } }
    entry = @user.workout_log_exercises.last
    measured = entry.workout_sets.create!(weight_used: 80, reps_completed: 7, rest_seconds: 135)
    typed = entry.workout_sets.create!(weight_used: 80, reps_completed: 6, rest_seconds: 180, rest_approx: true)
    page = workout_exercise_path(@planned, date: Date.current)

    # one box (owner, 2026-12-02), digits only, the colon put in as they are typed (clock_input_controller.js)
    get page
    assert_select "input#rest_set_#{measured.id}[form=edit_set_#{measured.id}][name='workout_set[rest_clock]'][value='02:15'][placeholder='00:00'][inputmode=numeric]", 1
    assert_select "input#rest_set_#{typed.id}[value='03:00']", 1

    patch workout_set_path(measured, workout_exercise_id: @planned.id, date: Date.current), params: { workout_set: { rest_clock: "01:30" } }
    assert_redirected_to page
    assert_equal [90, false], [measured.reload.rest_seconds, measured.rest_approx]
    # sent as it was (a note saved with the set), the rest is left as it is, "about" included
    patch workout_set_path(typed), params: { workout_set: { rest_clock: "03:00", notes: "Felt strong" } }
    assert_equal [180, true], [typed.reload.rest_seconds, typed.rest_approx]
    # whole minutes keep it about; seconds make it exact
    patch workout_set_path(typed), params: { workout_set: { rest_clock: "04:00" } }
    assert_equal [240, true], [typed.reload.rest_seconds, typed.rest_approx]
    patch workout_set_path(typed), params: { workout_set: { rest_clock: "04:20" } }
    assert_equal [260, false], [typed.reload.rest_seconds, typed.rest_approx]
    # digits without the colon read the same, from the right; empty takes the rest off
    patch workout_set_path(measured), params: { workout_set: { rest_clock: "245" } }
    assert_equal 165, measured.reload.rest_seconds
    patch workout_set_path(measured), params: { workout_set: { rest_clock: "" } }
    assert_nil measured.reload.rest_seconds
  end

  test "another user's rest timer is not found" do
    log = @admin.workout_logs.create!(workout: "Push", date: Date.current)
    theirs = log.workout_log_exercises.create!(exercise: @squat)
    [:post, :patch, :delete].each do |verb|
      send(verb, workout_log_exercise_rest_path(theirs))
      assert_response :not_found
      sign_in @user # a 404 drops the test session
    end
    assert_nil theirs.reload.rest_started_at
  end

  test "the rest clock is m:ss under an hour and h:mm:ss from one" do
    helper = Object.new.extend(ApplicationHelper)
    assert_equal ["0:05", "2:15", "59:59", "1:00:00"], [5, 135, 3599, 3600].map { |s| helper.short_clock(s) }
  end
end
