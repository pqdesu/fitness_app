# The machine a free weight is done on (owner, 2026-12-01): "Dumbbell · Bench", "Barbell · Squat rack".
# Also tidies the standard catalogue, which db/seeds/standard.rb only adds to: Smith is a type of
# machine now, not a machine, and "Cable crossover" is "Crossover". Lifts keep their names as text, so
# theirs change too. master (sharing the development database) reads these names as plain text.
class AddFreeWeightMachineAndTidyEquipment < ActiveRecord::Migration[8.1]
  LIFTS = %i[exercises workout_exercises workout_log_exercises].freeze

  def up
    LIFTS.each do |table|
      add_column table, :free_weight_machine, :string
      execute "UPDATE #{table} SET equipment_name = 'Crossover' WHERE equipment_name = 'Cable crossover'"
      execute <<~SQL.squish
        UPDATE #{table} SET machine_type = COALESCE(NULLIF(machine_type, ''), 'Smith'), equipment_name = NULL
        WHERE equipment = 'machine' AND equipment_name = 'Smith machine'
      SQL
    end
    execute "DELETE FROM equipment_items WHERE kind = 'machine' AND LOWER(name) = 'smith machine'"
    execute <<~SQL.squish
      DELETE FROM equipment_items WHERE kind = 'machine' AND LOWER(name) = 'cable crossover'
        AND EXISTS (SELECT 1 FROM equipment_items WHERE kind = 'machine' AND LOWER(name) = 'crossover')
    SQL
    execute "UPDATE equipment_items SET name = 'Crossover' WHERE kind = 'machine' AND LOWER(name) = 'cable crossover'"
  end

  # The renamed names are not put back: which lifts had them is not kept.
  def down
    LIFTS.each { |table| remove_column table, :free_weight_machine }
  end
end
