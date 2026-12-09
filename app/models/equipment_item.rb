# The equipment catalogue an admin keeps: the free weights and the machines a lift is done on, and
# the types of machine, and the machines free weights are used on (a bench, a squat rack). Users pick
# from it (shared/_equipment_fields); a lift stores the names, and a rename follows on exercises and plans.
class EquipmentItem < ApplicationRecord
  KINDS = { "free_weights" => "Free weights", "free_weight_machine" => "Machines for free weights",
            "machine" => "Machines", "machine_type" => "Machine types" }.freeze

  normalizes :name, with: ->(name) { name.squish.presence }

  validates :name, presence: true, length: { maximum: 60 }, uniqueness: { scope: :kind, case_sensitive: false }

  # Its name in Portuguese, shown instead of the name to a user reading the app in Portuguese
  # (LiftsHelper#name_text); empty, the name shows as typed.
  normalizes :name_pt, with: ->(name) { name.squish.presence }
  validates :name_pt, length: { maximum: 60 }
  validates :kind, inclusion: { in: KINDS.keys, message: :not_listed }

  after_update :rename_on_lifts, if: -> { saved_change_to_name? && !saved_change_to_kind? }

  def self.names(kind)
    where(kind:).order(:name).pluck(:name)
  end

  private

  # Lifts store the names: a rename is carried to every exercise and plan that has it; a logged
  # workout keeps the name it was trained with (owner, 2026-12-09).
  def rename_on_lifts
    old_name, new_name = saved_change_to_name
    # Free weights and machines are a lift's equipment_name, under its equipment of that kind.
    column, scope = kind.in?(%w[free_weights machine]) ? [:equipment_name, { equipment: kind }] : [kind.to_sym, {}]
    [Exercise, WorkoutExercise].each do |lifts|
      lifts.where(scope).where(column => old_name).update_all(column => new_name)
    end
  end
end
