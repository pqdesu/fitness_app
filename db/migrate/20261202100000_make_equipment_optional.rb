# Equipment is optional (owner, 2026-12-02): a lift or an exercise may have none ("Not set"), which is
# what a bare "Free weights" (no free weight, no machine for it) has meant so far. Bodyweight is no
# longer an equipment but a mark on each set, beside its weight. master (sharing the development
# database) cannot read a lift with no equipment: run this once the branch is merged.
class MakeEquipmentOptional < ActiveRecord::Migration[8.1]
  LIFTS = %i[exercises workout_exercises workout_log_exercises].freeze

  def up
    add_column :workout_sets, :bodyweight, :boolean, default: false, null: false
    execute <<~SQL.squish
      UPDATE workout_sets SET bodyweight = TRUE
      WHERE workout_log_exercise_id IN (SELECT id FROM workout_log_exercises WHERE equipment = 'bodyweight')
    SQL

    LIFTS.each do |table|
      change_column_default table, :equipment, from: "free_weights", to: nil
      change_column_null table, :equipment, true
      execute <<~SQL.squish
        UPDATE #{table} SET equipment = NULL, equipment_name = NULL
        WHERE equipment = 'bodyweight'
           OR (equipment = 'free_weights' AND equipment_name IS NULL AND free_weight_machine IS NULL)
      SQL
    end
  end

  def down
    LIFTS.each do |table|
      execute "UPDATE #{table} SET equipment = 'free_weights' WHERE equipment IS NULL"
      change_column_null table, :equipment, false
      change_column_default table, :equipment, from: nil, to: "free_weights"
    end
    execute <<~SQL.squish
      UPDATE workout_log_exercises SET equipment = 'bodyweight', equipment_name = NULL, free_weight_machine = NULL
      WHERE id IN (SELECT workout_log_exercise_id FROM workout_sets WHERE bodyweight)
    SQL
    remove_column :workout_sets, :bodyweight
  end
end
