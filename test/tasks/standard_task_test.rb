require "test_helper"
require "rake"

# bin/rails seed:standard (lib/tasks/seed.rake, db/seeds/standard.rb): the catalogue every install,
# the deployed app included, starts with (owner, 2026-12-01).
class StandardTaskTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks unless Rake::Task.task_defined?("seed:standard")
  end

  test "creates the standard tags, equipment and shared exercises once, keeping what is there" do
    tag = SetTag.create!(name: "warm-up", name_pt: "Aquece")
    own_squat = User.create!(email: "lifter@example.com", password: "secret123").exercises.create!(name: "Squat")

    run_task

    assert_equal %w[1\ Partial 2\ Partials Assisted Drop\ set Superset warm-up], SetTag.order(:name).pluck(:name)
    assert_equal "Aquece", tag.reload.name_pt, "an existing Portuguese name is kept"
    assert_equal "Bi-set", SetTag.find_by!(name: "Superset").name_pt
    assert_equal %w[Barbell Dumbbell EZ\ bar Kettlebell Straight\ Bar W\ Bar Weight\ plate],
                 EquipmentItem.where(kind: "free_weights").order(:name).pluck(:name)
    assert_equal %w[Cable Pin\ loaded Plate\ loaded Smith], EquipmentItem.where(kind: "machine_type").order(:name).pluck(:name)
    assert_equal 11, EquipmentItem.where(kind: "machine").count
    # a user's own Squat does not stand in for the shared one
    assert Exercise.where(user_id: nil, name: "Squat").exists?
    assert_equal "Squat", own_squat.reload.name
    assert_equal 18, Exercise.where(user_id: nil).count
    assert_equal 1, User.count, "no user is created"

    counts = [SetTag.count, EquipmentItem.count, Exercise.count]
    run_task
    assert_equal counts, [SetTag.count, EquipmentItem.count, Exercise.count], "a second run adds nothing"
  end

  private

  def run_task
    task = Rake::Task["seed:standard"]
    task.reenable
    capture_io { task.invoke }
  end
end
