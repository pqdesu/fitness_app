require "test_helper"

class EquippedTest < ActiveSupport::TestCase
  test "the label says which free weight, or the machine's type, which machine and brand, and nothing when not set" do
    lift = WorkoutExercise.new(name: "Fly")
    assert_nil lift.equipment
    assert_nil lift.equipment_label
    lift.equipment = "free_weights"
    assert_equal "Free weights", lift.equipment_label
    lift.equipment_name = "Dumbbell"
    assert_equal "Dumbbell", lift.equipment_label
    lift.assign_attributes(equipment: "machine", equipment_name: nil, machine_brand: "Acme")
    assert_equal "Machine · Acme", lift.equipment_label
    lift.assign_attributes(machine_type: "Plate loaded", equipment_name: "Pec Deck", machine_brand: "MTorture")
    assert_equal "Plate loaded Pec Deck · MTorture", lift.equipment_label
    lift.machine_brand = nil
    assert_equal "Plate loaded Pec Deck", lift.equipment_label
    lift.assign_attributes(machine_type: nil, equipment_name: nil)
    assert_equal "Machine", lift.equipment_label
  end

  test "bodyweight is not an equipment any more" do
    lift = WorkoutExercise.new(name: "Pull-up", equipment: "bodyweight")
    assert_not lift.valid?
    assert lift.errors[:equipment].any?
  end

  test "only a machine keeps a type and a brand, Not set keeps nothing, and a changed kind drops the old name" do
    user = User.create!(email: "lifter@example.com", password: "secret123")
    day = user.splits.create!(name: "PPL").workout_days.create!(day: "Push", weekday: 1)
    lift = day.workout_exercises.create!(name: "Press", equipment: "machine", machine_type: "Pin loaded",
                                         equipment_name: "Chest press", machine_brand: "Hammer")

    lift.update!(equipment: "free_weights")
    assert_equal [nil, nil, nil], [lift.equipment_name, lift.machine_type, lift.machine_brand]
    lift.update!(equipment_name: " Dumbbell ")
    assert_equal "Dumbbell", lift.equipment_name
    lift.update!(equipment: "", equipment_name: "Dumbbell")
    assert_equal [nil, nil], [lift.equipment, lift.equipment_name]
  end

  test "a free weight reads with the machine it is done on, and only free weights keep that machine" do
    lift = WorkoutExercise.new(name: "Squat", equipment: "free_weights", free_weight_machine: "Squat rack")
    assert_equal "Free weights · Squat rack", lift.equipment_label
    lift.equipment_name = "Barbell"
    assert_equal "Barbell · Squat rack", lift.equipment_label

    user = User.create!(email: "lifter@example.com", password: "secret123")
    day = user.splits.create!(name: "PPL").workout_days.create!(day: "Legs", weekday: 1)
    lift = day.workout_exercises.create!(name: "Squat", equipment: "free_weights", equipment_name: "Barbell", free_weight_machine: " Squat rack ")
    assert_equal "Squat rack", lift.free_weight_machine
    lift.update!(equipment: nil)
    assert_nil lift.free_weight_machine
  end
end
