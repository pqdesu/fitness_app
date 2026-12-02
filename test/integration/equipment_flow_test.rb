require "test_helper"

# The equipment catalogue every user keeps (owner, 2026-12-01), and a lift's equipment chosen from it.
class EquipmentFlowTest < FlowTest
  setup do
    @dumbbell = EquipmentItem.create!(name: "Dumbbell", kind: "free_weights")
    @pec_deck = EquipmentItem.create!(name: "Pec Deck", kind: "machine")
    @plate = EquipmentItem.create!(name: "Plate loaded", kind: "machine_type")
  end

  test "every user manages the equipment catalogue" do
    sign_in @user
    get edit_user_registration_path
    assert_select "a[href=?]", admin_equipment_items_path, text: /Equipment/
    get admin_equipment_items_path
    assert_select "#equipment-free-weights .row-title", "Dumbbell"
    assert_select "#equipment-machine .row-title", "Pec Deck"
    assert_select "#equipment-machine-type .row-title", "Plate loaded"
    assert_select "#equipment-free-weights .actions-menu a[href=?]", edit_admin_equipment_item_path(@dumbbell)

    post admin_equipment_items_path, params: { equipment_item: { name: "  Barbell ", kind: "free_weights" } }
    assert_redirected_to admin_equipment_items_path
    assert_equal "free_weights", EquipmentItem.find_by!(name: "Barbell").kind
    # one of each name per kind
    post admin_equipment_items_path, params: { equipment_item: { name: "dumbbell", kind: "free_weights" } }
    assert_response :unprocessable_content
    post admin_equipment_items_path, params: { equipment_item: { name: "Hammer", kind: "tool" } }
    assert_response :unprocessable_content

    patch admin_equipment_item_path(@pec_deck), params: { equipment_item: { name: "Pec deck fly", kind: "machine" } }
    assert_equal "Pec deck fly", @pec_deck.reload.name
    delete admin_equipment_item_path(@dumbbell)
    assert_not EquipmentItem.exists?(@dumbbell.id)
  end

  test "a lift's equipment is picked from the catalogue: which free weight, or the machine's type, which machine and brand" do
    sign_in @user
    day = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: Date.current.wday)
    planned = day.workout_exercises.create!(exercise: @bench)
    page = workout_exercise_path(planned, date: Date.current)

    get page
    # equipment is optional (owner, 2026-12-02): Not set is the first pill, and the one a lift starts with
    assert_select "input[type=radio][name='workout_exercise[equipment]']", 3
    assert_select "input[type=radio][name='workout_exercise[equipment]'][value=''][checked]", 1
    assert_select "label[for$=_equipment_none]", "Not set"
    assert_select "legend", "Equipment (optional)"
    assert_select ".choice-current.is-unset", "Not set"
    assert_select "[data-reveal-value=free_weights] input[type=radio][name='workout_exercise[equipment_name]'][value=Dumbbell]", 1
    assert_select "[data-reveal-value=machine] input[type=radio][name='workout_exercise[machine_type]'][value='Plate loaded']", 1
    assert_select "[data-reveal-value=machine] input[type=radio][name='workout_exercise[equipment_name]'][value='Pec Deck']", 1
    assert_select "[data-reveal-value=machine] input[name='workout_exercise[machine_brand]']", 1

    # every pill can be tapped: its label points at its radio, names with a space ("Plate loaded") too
    radio_ids = css_select(".choices input[type=radio]").map { |radio| radio["id"] }
    assert_equal radio_ids, css_select(".choices label").map { |label| label["for"] }
    assert_select ".choices input[type=radio][value='Plate loaded'][id$=_Plate_loaded]", 1
    # the names are folded to a row with the current choice, opened by tapping it; picking one folds them again.
    # The lists have no "Not set" pill of their own (owner, 2026-12-02): Not set is the equipment's.
    assert_select "fieldset.is-folded[data-controller=choice-fold]", 3
    assert_select "fieldset.is-folded .choice-summary .choice-current", text: "Not set", count: 3
    assert_select "fieldset.is-folded .choices.collapse:not(.show) input[data-action~='choice-fold#pick']", 1 + 1 + 1
    assert_select "fieldset.is-folded .choices input[value='']", 0
    assert_select "fieldset.is-folded legend.visually-hidden", 3

    patch page, params: { workout_exercise: { equipment: "free_weights", equipment_name: "Dumbbell" } }
    assert_equal "Dumbbell", planned.reload.equipment_label
    get page
    assert_select "[data-reveal-value=free_weights] .choice-current", "Dumbbell"
    patch page, params: { workout_exercise: { equipment: "machine", machine_type: "Plate loaded", equipment_name: "Pec Deck", machine_brand: "MTorture" } }
    assert_equal "Plate loaded Pec Deck · MTorture", planned.reload.equipment_label
    # the first set's entry takes the plan's equipment
    post workout_exercise_workout_sets_path(planned, date: Date.current), params: { workout_set: { reps_completed: 8, weight_used: 40 } }
    assert_equal "Plate loaded Pec Deck · MTorture", planned.entry_on(Date.current).equipment_label

    # free weights again keep no machine detail
    patch page, params: { workout_exercise: { equipment: "free_weights", equipment_name: "" } }
    assert_equal [nil, nil, nil, "Free weights"], planned.reload.then { |p| [p.equipment_name, p.machine_type, p.machine_brand, p.equipment_label] }
    # a machine needs no brand (owner, 2026-12-02)
    patch page, params: { workout_exercise: { equipment: "machine", machine_type: "Plate loaded", equipment_name: "Incline press", machine_brand: "" } }
    assert_equal "Plate loaded Incline press", planned.reload.equipment_label
    # Not set keeps nothing, and the lift shows no equipment chip
    patch page, params: { workout_exercise: { equipment: "", machine_type: "Plate loaded" } }
    assert_equal [nil, nil, nil, nil, nil], planned.reload.then { |p| [p.equipment, p.equipment_name, p.machine_type, p.machine_brand, p.equipment_label] }
    get page
    assert_select ".page-header .chip", 0
    assert_select "input[type=radio][name='workout_exercise[equipment]'][value=''][checked]", 1

    # a name taken out of the catalogue stays on the lift that has it, and is still offered there
    patch page, params: { workout_exercise: { equipment: "free_weights", equipment_name: "Dumbbell" } }
    @dumbbell.destroy!
    get page
    assert_select "input[type=radio][name='workout_exercise[equipment_name]'][value=Dumbbell][checked]", 1
    assert_equal "Dumbbell", planned.reload.equipment_label
  end

  test "a new exercise sets the equipment its lifts start with, and can be unilateral" do
    sign_in @user
    day = @user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: Date.current.wday)
    picker = "#exercise-picker-#{day.id}"

    get split_path(day.split)
    assert_select "#{picker} input[type=radio][name='exercise[equipment]'][value=machine]", 1
    # "Create your own" folds the equipment, which is optional (owner, 2026-12-02)
    assert_select "#{picker} button.choice-summary[aria-controls$=_new_equipment_fold]", /Equipment \(optional\)\s+Not set/
    assert_select "#{picker} .equipment-fields.collapse:not(.show) input[name='exercise[equipment]'][value=''][checked]", 1
    assert_select "#{picker} input[type=checkbox][name='exercise[unilateral]']", 1

    post workout_day_workout_exercises_path(day), params: { exercise: {
      name: "Single arm pec deck", muscle_group: "Chest", unilateral: "1",
      equipment: "machine", machine_type: "Plate loaded", equipment_name: "Pec Deck", machine_brand: "MTorture"
    } }
    exercise = @user.exercises.find_by!(name: "Single arm pec deck")
    assert exercise.unilateral?
    planned = day.workout_exercises.find_by!(exercise:)
    assert_equal "Plate loaded Pec Deck · MTorture", planned.equipment_label

    # the lift can change it; the exercise keeps what new lifts start with
    patch workout_exercise_path(planned, date: Date.current), params: { workout_exercise: { equipment: "free_weights" } }
    assert_equal "Free weights", planned.reload.equipment_label
    assert_equal "Plate loaded Pec Deck · MTorture", exercise.reload.equipment_label

    # added to a workout while training, it starts with the exercise's equipment too
    other = @user.splits.create!(name: "Other").workout_days.create!(day: "Upper", weekday: Date.current.wday)
    post workout_day_workout_log_exercises_path(other, date: Date.current), params: { exercise_ids: [exercise.id] }
    assert_equal "Plate loaded Pec Deck · MTorture", @user.workout_log_exercises.find_by!(exercise:).equipment_label

    # unilateral is a pill beside the equipment on the exercise's page and the workout's (owner, 2026-12-01)
    get workout_exercise_path(planned, date: Date.current)
    assert_select ".page-header p", /\AFree weights\s+Unilateral\z/
    assert_select ".page-header p .chip", "Unilateral"
    get workout_day_path(day, date: Date.current)
    assert_select ".list-rows .chip", "Free weights"
    assert_select ".list-rows .small", "Chest"
    assert_select ".list-rows .chip", "Unilateral"
    get exercises_path
    assert_select "td", text: /Single arm pec deck.*Unilateral/m

    # the edit page marks an existing exercise unilateral, or not
    patch exercise_path(exercise), params: { exercise: { unilateral: "0" } }
    assert_not exercise.reload.unilateral?
  end

  # A free weight is done on a bench or in a squat rack, picked apart from it (owner, 2026-12-01):
  # "Dumbbell · Bench". Those machines are a kind of their own, offered only with free weights.
  test "a free weight lift also picks the machine it is done on, and a machine lift links to add a machine" do
    rack = EquipmentItem.create!(name: "Squat rack", kind: "free_weight_machine")
    sign_in @user
    get admin_equipment_items_path
    assert_select "#equipment-free-weight-machine .row-title", "Squat rack"
    get admin_equipment_items_path(kind: "machine")
    assert_select "input[type=radio][name='equipment_item[kind]'][value=machine][checked]", 1

    day = @user.splits.create!(name: "PPL").workout_days.create!(day: "Legs", weekday: Date.current.wday)
    planned = day.workout_exercises.create!(exercise: @bench)
    page = workout_exercise_path(planned, date: Date.current)
    get page
    assert_select "[data-reveal-value=free_weights] input[type=radio][name='workout_exercise[free_weight_machine]'][value='Squat rack']", 1
    assert_select "[data-reveal-value=machine] input[name='workout_exercise[free_weight_machine]']", 0
    assert_select "[data-reveal-value=machine] a[href=?]", admin_equipment_items_path(kind: "machine")

    patch page, params: { workout_exercise: { equipment: "free_weights", equipment_name: "Dumbbell", free_weight_machine: "Squat rack" } }
    assert_equal ["Dumbbell", "Squat rack", "Dumbbell · Squat rack"],
                 planned.reload.then { |p| [p.equipment_name, p.free_weight_machine, p.equipment_label] }
    get page
    assert_select "[data-reveal-value=free_weights] input[value='Squat rack'][checked]", 1

    patch page, params: { workout_exercise: { equipment: "machine", machine_brand: "Acme" } }
    assert_nil planned.reload.free_weight_machine
  end
end
