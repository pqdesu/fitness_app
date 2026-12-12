require "test_helper"

# Empty workouts in the lists, the last-time line, and the installable app (manifest, layout tags).
class PolishDataFlowTest < FlowTest
  setup do
    @split = @user.splits.create!(name: "PPL")
    @day = @split.workout_days.create!(day: "Push", weekday: Date.current.wday)
    @planned = @day.workout_exercises.create!(exercise: @bench)
  end

  test "History and Recent say Timer only or Nothing logged, not zero counts" do
    sign_in @user
    WorkoutLog.create!(user: @user, workout_day: @day, date: Date.current - 14, started_at: Time.current)
    WorkoutLog.create!(user: @user, workout_day: @day, date: Date.current - 7).workout_log_exercises.create!(exercise: @bench)
    get workout_logs_path
    assert_select ".history-counts", text: "Timer only"
    assert_response :success
    assert_no_match(/0 exercises/, response.body)

    # an emptied one has no exercises at all
    WorkoutLog.where(date: Date.current - 7).first.workout_log_exercises.destroy_all
    get workout_logs_path
    assert_select ".history-counts", text: "Nothing logged"

    # Home's Recent workouts leave them out; History still lists them
    get root_path
    assert_select ".recent-row", 0
    assert_no_match(/Timer only|Nothing logged/, response.body)
  end

  test "the exercise page says what was done last time, not on cardio or when there is none" do
    sign_in @user
    get workout_exercise_path(@planned)
    assert_select ".last-time", false

    entry = @planned.entry_on!(Date.current - 7)
    8.times { |i| entry.workout_sets.create!(reps_completed: 8 + i, weight_used: 100 + i) }
    get workout_exercise_path(@planned)
    assert_select ".last-time", text: /Last time · #{Regexp.escape(ApplicationController.helpers.short_date(Date.current - 7))}: 100×8 · 101×9 · 102×10 · 103×11 · 104×12 · 105×13 · …/

    cardio = Exercise.create!(name: "Treadmill", muscle_group: "Cardio")
    run = @day.workout_exercises.create!(exercise: cardio)
    get workout_exercise_path(run)
    assert_select ".last-time", false
  end

  test "an exercise page with no exercise behind it finds last time by its name" do
    sign_in @user
    last_week = ApplicationController.helpers.short_date(Date.current - 7)

    # a plan row loaded with no exercise (seed data), and earlier sets of that name
    @planned.entry_on!(Date.current - 7).workout_sets.create!(reps_completed: 8, weight_used: 100)
    unlinked = @day.workout_exercises.create!(name: @bench.name)
    get workout_exercise_path(unlinked)
    assert_select ".last-time", text: /Last time · #{Regexp.escape(last_week)}: 100×8/

    # an exercise added while training, whose exercise was deleted afterwards
    curl = @user.exercises.create!(name: "Spider curl")
    WorkoutLog.find_by!(date: Date.current - 7).workout_log_exercises.create!(exercise: curl)
              .workout_sets.create!(reps_completed: 12, weight_used: 20)
    today = WorkoutLog.create!(user: @user, workout_day: @day, date: Date.current).workout_log_exercises.create!(exercise: curl)
    curl.destroy!
    get workout_log_exercise_path(today)
    assert_select ".last-time", text: /Last time · #{Regexp.escape(last_week)}: 20×12/
  end

  test "the manifest is JSON and the layout points at it and the icons" do
    get pwa_manifest_path
    assert_response :success
    assert_equal "application/json", response.media_type
    json = JSON.parse(response.body)
    assert_equal ["FitnessApp", "standalone"], json.values_at("name", "display")
    assert_equal %w[192x192 512x512 512x512], json["icons"].pluck("sizes")
    json["icons"].each { |icon| assert File.exist?(Rails.root.join("public", icon["src"].delete_prefix("/"))) }

    get new_user_session_path
    assert_select "link[rel=manifest][href=?]", pwa_manifest_path
    assert_select "meta[name=theme-color][content='#FFFFFF']"
    assert_select "link[rel=apple-touch-icon][href=?]", "/icon-180.png"
    assert_select "link[rel=icon][href=?]", "/icon.svg"
  end
end
