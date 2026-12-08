require "test_helper"

# The workout page fixes (Issues.md "Workout page", owner 2026-12-01): the "Add exercises" footer,
# Home's Continue once the timer runs, and an exercise's one-sided setting changed from a workout.
class WorkoutPageFlowTest < FlowTest
  setup do
    sign_in @user
    @day = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: Date.current.wday)
    @planned = @day.workout_exercises.create!(exercise: @bench)
  end

  test "the picker's footer is a blue Create, with Add selected hidden until an exercise is ticked" do
    get workout_day_path(@day, date: Date.current)
    assert_select "form#exercise-picker-create[action=?]", workout_day_workout_log_exercises_path(@day, date: Date.current)
    assert_select "#exercise-picker-create input[type=submit], #exercise-picker-create button[type=submit]", 0
    assert_select "#exercise-picker .modal-footer button.btn-primary[type=submit][form=exercise-picker-create]:not([hidden])", "Create"
    assert_select "#exercise-picker .modal-footer button.btn-primary[type=submit][form=exercise-picker-form][hidden]", "Add selected"
    assert_select "#exercise-picker .btn-light", text: "Create", count: 0
  end

  test "Home says Continue once today's workout has its timer started, with nothing in it" do
    get root_path
    assert_select ".today .today-foot a.btn-primary", "Start workout"
    WorkoutLog.create!(user: @user, workout_day: @day, date: Date.current, started_at: Time.current)
    get root_path
    assert_select ".today .today-foot a.btn-primary[href=?]", workout_day_path(@day, date: Date.current), text: "Continue"
  end

  test "an exercise's one-sided setting is changed from the workout and shown as a pill" do
    log = @day.workout_logs.create!(date: Date.current)
    extra = log.workout_log_exercises.create!(exercise: @squat)
    get workout_day_path(@day, date: Date.current)
    # both the planned row and the one added while training have the pencil to the exercise
    assert_select "a.row-action[href=?]", edit_exercise_path(@bench, workout_day_id: @day.id)
    assert_select "a.row-action[href=?]", edit_exercise_path(@squat, workout_day_id: @day.id)
    assert_select ".chip", text: "Unilateral", count: 0

    # from the exercise page: saving comes back to it
    page = workout_exercise_path(@planned, date: Date.current)
    get page
    assert_select "a.row-action[href=?]", edit_exercise_path(@bench, return_to: page)
    get edit_exercise_path(@bench, return_to: page)
    assert_select "input[type=hidden][name=return_to][value=?]", page
    assert_select "a.btn-light[href=?]", page, text: "Cancel"
    patch exercise_path(@bench), params: { exercise: { unilateral: "1" }, return_to: page }
    assert_redirected_to page
    assert @bench.reload.unilateral?
    get page
    assert_select ".page-header .chip", "Unilateral"
    get workout_day_path(@day, date: Date.current)
    assert_select ".chip", text: "Unilateral", count: 1

    # from a logged workout's card: its ⋯ menu has Edit exercise, coming back to that workout
    log_page = workout_log_path(log)
    get log_page
    assert_select "#entry-#{extra.id} .actions-menu a[href=?]", edit_exercise_path(@squat, return_to: log_page), text: /Edit exercise/
    patch exercise_path(@squat), params: { exercise: { unilateral: "1" }, return_to: log_page }
    assert_redirected_to log_page
    get log_page
    assert_select "#entry-#{extra.id} .chip", "Unilateral"
  end

  # One page per exercise (Issues.md "Workout", owner 2026-12-08): an exercise added while training
  # opens the same exercise page as a planned one, and so does every row of a logged workout.
  test "an exercise added while training opens its own exercise page, and saving returns to it" do
    log = @day.workout_logs.create!(date: Date.current)
    extra = log.workout_log_exercises.create!(exercise: @squat)
    page = workout_log_exercise_path(extra)

    get workout_day_path(@day, date: Date.current)
    assert_select ".day-in-workout a.row-link[href=?]", page
    assert_select "a.row-link[href^=?]", workout_log_path(log), 0

    get page
    assert_response :success
    assert_select "h1", "Squat"
    assert_select "form[action^=?]", workout_log_exercise_workout_sets_path(extra)
    assert_select "#equipment-form"
    assert_select ".collapse[id^=entry-]", 0

    post workout_log_exercise_workout_sets_path(extra), params: { workout_set: { weight_used: 100, reps_completed: 5 } }
    assert_redirected_to page
    get page
    assert_select "table.set-table tbody", 1
    assert_select ".exercise-note"

    post workout_log_exercise_rest_path(extra)
    assert_redirected_to page
    patch workout_log_exercise_path(extra), params: { workout_log_exercise: { notes: "Felt strong" } }
    assert_redirected_to page
    assert_equal "Felt strong", extra.reload.notes

    set = extra.workout_sets.sole
    patch workout_set_path(set), params: { workout_set: { reps_completed: 6, weight_used: 100 } }
    assert_redirected_to page
    delete workout_set_path(set)
    assert_redirected_to page
  end

  test "an added exercise's page lights the Home tab on today's workout, History on an earlier one" do
    today = @day.workout_logs.create!(date: Date.current).workout_log_exercises.create!(exercise: @squat)
    earlier = @day.workout_logs.create!(date: Date.current - 7).workout_log_exercises.create!(exercise: @squat)
    get workout_log_exercise_path(today)
    assert_select "nav.bottom-nav a.active > span:not(.bottom-nav-icon)", "Home"
    get workout_log_exercise_path(earlier)
    assert_select "nav.bottom-nav a.active > span:not(.bottom-nav-icon)", "History"
  end

  test "the exercise page of an added exercise keeps Home as the way back" do
    log = @day.workout_logs.create!(date: Date.current)
    extra = log.workout_log_exercises.create!(exercise: @squat)
    post workout_log_exercise_workout_sets_path(extra, from: "dashboard"), params: { workout_set: { weight_used: 100, reps_completed: 5 } }
    assert_redirected_to workout_log_exercise_path(extra, from: "dashboard")
  end

  test "an added cardio exercise's rows are added from its exercise page" do
    treadmill = Exercise.create!(name: "Treadmill", muscle_group: "Cardio")
    log = @day.workout_logs.create!(date: Date.current)
    extra = log.workout_log_exercises.create!(exercise: treadmill)
    get workout_log_exercise_path(extra)
    assert_select "input[name='cardio_entry[minutes]']"
    assert_select "[name='workout_set[reps_completed]']", 0
    post workout_log_exercise_cardio_entries_path(extra), params: { cardio_entry: { minutes: "10", seconds: "0" } }
    assert_redirected_to workout_log_exercise_path(extra)
    assert_equal 600, extra.cardio_entries.sole.duration_seconds
  end

  test "a logged workout is a list of exercises, each one link to its exercise page" do
    log = @user.workout_logs.create!(workout: "Push", date: Date.current)
    bench = log.workout_log_exercises.create!(exercise: @bench)
    squat = log.workout_log_exercises.create!(exercise: @squat)
    get workout_log_path(log)
    [bench, squat].each do |entry|
      assert_select "#entry-#{entry.id} a.row-link[href=?]", workout_log_exercise_path(entry)
      assert_select "#entry-#{entry.id} .drag-handle"
    end
    assert_select ".entry-card", 0
    assert_select ".collapse[id^=entry-]", 0
    assert_select "form.set-form", 0
    # with Home as the way in, the exercise page keeps Home as the way back
    get workout_log_path(log, from: "dashboard")
    assert_select "#entry-#{bench.id} a.row-link[href=?]", workout_log_exercise_path(bench, from: "dashboard")
  end

  test "an exercise has no separate Edit page any more" do
    log = @user.workout_logs.create!(workout: "Push", date: Date.current)
    entry = log.workout_log_exercises.create!(exercise: @bench)
    get "/workout_log_exercises/#{entry.id}/edit"
    assert_response :not_found
  end

  test "the Today box's exercises link to their exercise pages" do
    log = @day.workout_logs.create!(date: Date.current)
    entry = log.workout_log_exercises.create!(exercise: @bench)
    entry.workout_sets.create!(weight_used: 80, reps_completed: 6)
    get root_path
    assert_select ".today-lifts a[href=?]", workout_log_exercise_path(entry, from: "dashboard")
  end

  test "an exercise's edit never returns to another site" do
    patch exercise_path(@bench), params: { exercise: { unilateral: "1" }, return_to: "https://evil.example.com/" }
    assert_redirected_to exercises_path
  end
end
