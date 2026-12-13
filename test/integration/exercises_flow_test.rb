require "test_helper"

# The exercise catalogue and a user's own exercises.
class ExercisesFlowTest < FlowTest
  # Owner, 2026-12-01: every user adds to the catalogue and edits it; only an admin deletes from it.
  test "every user adds to the catalogue and edits it, and only an admin deletes from it" do
    sign_in @user
    get exercises_path
    assert_select "a[href=?]", new_exercise_path, text: /New exercise/
    # a shared exercise has Edit in its ⋯ menu, but no Delete
    assert_select ".actions-menu a[href=?]", edit_exercise_path(@bench), text: /Edit/
    assert_select ".actions-menu form.button_to[action=?]", exercise_path(@bench), count: 0
    get new_exercise_path
    assert_response :success
    # equipment is optional (owner, 2026-12-02): one closed row, "Equipment (optional) · Not set", that opens the pills
    assert_select "button.choice-summary[data-bs-target='#exercise_equipment_fold'][aria-expanded=false]", /Equipment \(optional\)\s+Not set/
    assert_select "#exercise_equipment_fold.equipment-fields.collapse:not(.show) input[name='exercise[equipment]'][value=''][checked]", 1
    # a pick shows in the folded row (reveal_controller.js), and Cardio hides the whole section with its hint
    assert_select ".equipment-section[data-controller=reveal] .choice-summary .choice-current[data-reveal-target=current]", "Not set"
    assert_select ".equipment-section + .form-text", 1
    post exercises_path, params: { exercise: { name: "Good morning", muscle_group: "Legs", shared: "1" } }
    assert_nil Exercise.find_by!(name: "Good morning").equipment
    assert Exercise.find_by!(name: "Good morning").shared?
    assert_match "added to the catalogue", flash[:notice]
    patch exercise_path(@bench), params: { exercise: { muscle_group: "Shoulders" } }
    assert_equal "Shoulders", @bench.reload.muscle_group
    delete exercise_path(@bench)
    assert_response :not_found
    assert Exercise.exists?(@bench.id)

    sign_in @admin
    get new_exercise_path
    assert_response :success
    post exercises_path, params: { exercise: { name: "", shared: "1" } }
    assert_response :unprocessable_content
    # the form offers the shared catalogue, ticked; unticked the exercise is the admin's own
    assert_select "input[type=checkbox][name='exercise[shared]'][checked]", 1
    post exercises_path, params: { exercise: { name: "Deadlift", muscle_group: "Back", shared: "1" } }
    deadlift = Exercise.find_by!(name: "Deadlift")
    assert deadlift.shared?
    assert_match "added to the catalogue", flash[:notice]
    post exercises_path, params: { exercise: { name: "Deadlift", muscle_group: "Back", shared: "1" } }
    assert_response :unprocessable_content
    post exercises_path, params: { exercise: { name: "Jefferson curl", muscle_group: "Back", shared: "0" } }
    private_lift = Exercise.find_by!(name: "Jefferson curl")
    assert_equal @admin, private_lift.user
    assert_match "added to your own exercises", flash[:notice]
    # the admin manages both; another user does not see the private one
    get exercises_path
    assert_select "td", text: /Jefferson curl.*Yours/m
    # one closed heading per muscle group, with how many exercises it has, that opens them
    assert_select "button.exercise-group[aria-expanded=false][data-bs-target='#exercises-back']", text: /Back\s+2/
    assert_select "#exercises-back.collapse:not(.show) td", text: /Jefferson curl/
    # edit and delete are in each exercise's ⋯ menu
    assert_select ".actions-menu a[href=?]", edit_exercise_path(private_lift), text: /Edit/
    assert_select ".actions-menu form.button_to[action=?][data-turbo-confirm] .fa-xmark", exercise_path(private_lift)
    assert_select "a[href=?]", edit_exercise_path(private_lift)
    assert_select "a[href=?]", edit_exercise_path(deadlift)
    patch exercise_path(private_lift), params: { exercise: { muscle_group: "Core" } }
    assert_equal "Core", private_lift.reload.muscle_group
    sign_in @user
    get exercises_path
    assert_select "td", text: /Jefferson curl/, count: 0
    assert_select "td", text: /Deadlift/
    sign_in @admin
    get edit_exercise_path(deadlift)
    assert_response :success
    patch exercise_path(deadlift), params: { exercise: { muscle_group: "Legs" } }
    assert_equal "Legs", deadlift.reload.muscle_group

    # an exercise that is in a plan is kept, with an explanation
    day = @admin.splits.create!(name: "PPL").workout_days.create!(day: "Legs", weekday: 2)
    day.workout_exercises.create!(exercise: deadlift)
    delete exercise_path(deadlift)
    assert Exercise.exists?(deadlift.id)
    assert_match "was not deleted", flash[:alert]

    delete exercise_path(@bench)
    assert_not Exercise.exists?(@bench.id)
  end

  test "every user renames an exercise from the workout day" do
    day = @admin.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    planned = day.workout_exercises.create!(exercise: @bench)
    own = Exercise.create!(name: "Cable fly", user: @user)
    users_day = @user.splits.create!(name: "Mine").workout_days.create!(day: "Push", weekday: 1)
    users_day.workout_exercises.create!(exercise: @bench)
    users_day.workout_exercises.create!(exercise: own)

    # a normal user has an edit button on the day for a catalogue exercise and for their own (owner, 2026-12-01)
    sign_in @user
    get workout_day_path(users_day)
    assert_select "a[href=?][aria-label=?]", edit_exercise_path(@bench, workout_day_id: users_day.id), "Edit Bench press"
    assert_select "a[href=?][aria-label=?]", edit_exercise_path(own, workout_day_id: users_day.id), "Edit Cable fly"

    sign_in @admin
    get workout_day_path(day)
    edit = edit_exercise_path(@bench, workout_day_id: day.id)
    assert_select "a[href=?][aria-label=?]", edit, "Edit Bench press"
    # the edit page belongs to the day it was opened from
    get edit
    assert_select ".back-link[href=?]", workout_day_path(day), count: 1
    assert_select "input[type=hidden][name=workout_day_id][value=?]", day.id.to_s
    assert_select ".form-actions a[href=?]", workout_day_path(day), text: "Cancel"
    patch exercise_path(@bench), params: { exercise: { name: "" }, workout_day_id: day.id }
    assert_response :unprocessable_content
    assert_select ".back-link[href=?]", workout_day_path(day)

    patch exercise_path(@bench), params: { exercise: { name: "Barbell bench press" }, workout_day_id: day.id }
    assert_redirected_to workout_day_path(day)
    assert_equal "Barbell bench press", planned.reload.name
    follow_redirect!
    assert_select ".row-title", "Barbell bench press"
    # someone else's day is not a place to go back to
    patch exercise_path(@bench), params: { exercise: { name: "Bench press" }, workout_day_id: users_day.id }
    assert_redirected_to exercises_path
  end

  test "an admin deletes an exercise from the Add exercises modal" do
    # On a Monday, so the Monday workouts below are today's: one still to come (from a Sunday) has no modal.
    travel_to Time.zone.local(2026, 11, 16, 12)
    day =@admin.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    day.workout_exercises.create!(exercise: @bench)
    own = Exercise.create!(name: "Cable fly", user: @user)
    users_day = @user.splits.create!(name: "Mine").workout_days.create!(day: "Push", weekday: 1)

    # a normal user has no × in the modal, not even for their own exercise
    sign_in @user
    get workout_day_path(users_day)
    assert_select ".picker-row", text: /Cable fly/
    assert_select ".picker-delete", 0

    # an admin has one on every row, each asking first; a shared exercise is deleted for everyone
    sign_in @admin
    page = workout_day_path(day)
    get page
    assert_select ".picker-row a.picker-delete[href=?][data-turbo-method=delete][data-turbo-confirm=?]",
                  exercise_path(@squat), "Delete Squat for everyone?"
    assert_select ".picker-row.is-taken a.picker-delete[href=?]", exercise_path(@bench)
    assert_select ".picker-delete", count: css_select(".picker-row").size

    # deleting goes back to the page the modal is on
    delete exercise_path(@squat), headers: { "HTTP_REFERER" => "http://www.example.com#{page}" }
    assert_redirected_to page
    assert_not Exercise.exists?(@squat.id)
    assert_match "Squat deleted", flash[:notice]

    # one in a plan is kept, with the explanation, on the same page
    delete exercise_path(@bench), headers: { "HTTP_REFERER" => "http://www.example.com#{page}" }
    assert_redirected_to page
    assert Exercise.exists?(@bench.id)
    assert_match "was not deleted", flash[:alert]

    # someone else's own exercise is not the admin's to see, so not to delete
    delete exercise_path(own)
    assert_response :not_found
  end

  test "the muscle group is chosen from the list, not typed" do
    sign_in @admin
    get edit_exercise_path(@bench)
    # Pills to tap, not a <select>, whose list can open past the bottom of a phone's screen
    assert_equal ["Other", *Exercise::MUSCLE_GROUPS], css_select("#exercise_muscle_group_list label").map(&:text)
    assert_select "input[type=radio][name='exercise[muscle_group]'][checked][value=Chest]"
    assert_select "input[type=text][name='exercise[muscle_group]']", 0
    assert_select "select", 0

    patch exercise_path(@bench), params: { exercise: { name: "Bench press", muscle_group: "Pecs" } }
    assert_response :unprocessable_content
    assert_equal "Chest", @bench.reload.muscle_group

    # empty is allowed: the exercise is listed under "Other"
    patch exercise_path(@bench), params: { exercise: { name: "Bench press", muscle_group: "" } }
    assert_redirected_to exercises_path
    assert_nil @bench.reload.muscle_group
    assert_equal "Other", @bench.group
  end

  # Owner, 2026-12-01: Edit exercise changes its equipment, and the user's own plans follow it.
  test "editing an exercise's equipment changes the user's plans, not logs or other users' plans" do
    mine = @user.splits.create!(name: "Mine").workout_days.create!(day: "Push", weekday: 1)
    planned = mine.workout_exercises.create!(exercise: @bench)
    logged = planned.entry_on!(Date.current - 1.day)
    others = @admin.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1).workout_exercises.create!(exercise: @bench)

    sign_in @user
    get edit_exercise_path(@bench)
    assert_select "input[name='exercise[equipment]']"
    assert_select "input[name='exercise[machine_brand]']"

    patch exercise_path(@bench), params: { exercise: { equipment: "machine", machine_brand: "Hammer" } }
    assert_equal %w[machine Hammer], [@bench.reload.equipment, @bench.machine_brand]
    assert_equal %w[machine Hammer], [planned.reload.equipment, planned.machine_brand]
    assert_nil logged.reload.equipment
    assert_nil others.reload.equipment

    # a save that leaves the equipment alone leaves the plans alone
    planned.update!(equipment: "free_weights")
    patch exercise_path(@bench), params: { exercise: { muscle_group: "Shoulders" } }
    assert_equal "free_weights", planned.reload.equipment
  end

  # Owner, 2026-12-01: the machine's type, name and brand as a chip on the split page and the workout pages.
  test "a lift's equipment is a chip on the split page and the workout pages, cardio has none" do
    split = @user.splits.create!(name: "Mine")
    day = split.workout_days.create!(day: "Push", weekday: Date.current.wday)
    planned = day.workout_exercises.create!(exercise: @bench, equipment: "machine", machine_type: "Plate loaded",
                                            equipment_name: "Chest press", machine_brand: "Hammer")
    day.workout_exercises.create!(exercise: Exercise.create!(name: "Treadmill", muscle_group: "Cardio"))
    log = planned.entry_on!(Date.current).workout_log
    label = "Plate loaded Chest press · Hammer"

    sign_in @user
    [split_path(split), workout_day_path(day), workout_log_path(log), workout_exercise_path(planned)].each do |path|
      get path
      assert_select ".chip", { text: label, count: 1 }, path
    end
    get split_path(split)
    assert_select ".chip", text: "Cardio", count: 0
    get workout_day_path(day)
    assert_select ".chip", text: "Cardio", count: 0
  end

  test "every user renames from a pencil on a planned row" do
    day = @admin.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    day.workout_exercises.create!(exercise: @bench)
    sign_in @admin
    get workout_day_path(day)
    assert_select "#day-exercises a[href=?][aria-label=?]", edit_exercise_path(@bench, workout_day_id: day.id), "Edit Bench press"

    users_day = @user.splits.create!(name: "Mine").workout_days.create!(day: "Push", weekday: 1)
    users_day.workout_exercises.create!(exercise: @bench)
    sign_in @user
    get workout_day_path(users_day)
    assert_select "#day-exercises a[href=?][aria-label=?]", edit_exercise_path(@bench, workout_day_id: users_day.id), "Edit Bench press"
  end
end
