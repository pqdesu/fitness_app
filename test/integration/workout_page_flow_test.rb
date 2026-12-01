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

  test "an exercise's edit never returns to another site" do
    patch exercise_path(@bench), params: { exercise: { unilateral: "1" }, return_to: "https://evil.example.com/" }
    assert_redirected_to exercises_path
  end
end
