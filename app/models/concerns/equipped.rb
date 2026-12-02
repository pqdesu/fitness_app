# The equipment of a lift (WorkoutExercise, WorkoutLogExercise, through Lift), or the one an
# Exercise starts its lifts with. It is optional (owner, 2026-12-02): none at all is "Not set".
# - free weights, maybe which one and the machine they are done on ("Dumbbell · Bench");
# - a machine: maybe its type, which machine and the brand the user types
#   ("Plate loaded Pec Deck · MTorture").
# Bodyweight is not an equipment: it is a mark on each set, beside its weight (WorkoutSet).
# The names are picked from the catalogue every user keeps (EquipmentItem) and stored as text, like a
# lift's exercise name, so a label stays when an item is deleted from the catalogue.
module Equipped
  extend ActiveSupport::Concern

  EQUIPMENT = { "free_weights" => "Free weights", "machine" => "Machine" }.freeze
  ATTRIBUTES = %i[equipment equipment_name free_weight_machine machine_type machine_brand].freeze

  included do
    before_validation :normalize_equipment

    validates :equipment, inclusion: { in: EQUIPMENT.keys }, allow_nil: true
    validates :equipment_name, :free_weight_machine, :machine_type, :machine_brand, length: { maximum: 60 }
  end

  def machine?
    equipment == "machine"
  end

  # "Dumbbell", "Dumbbell · Bench", "Free weights", "Plate loaded Pec Deck · MTorture", "Machine · MTorture",
  # "Machine"; nil when not set.
  # A block, given, turns each saved name into the reader's language (LiftsHelper#equipment_text);
  # the brand is the user's own words and stays as typed.
  def equipment_label(&translate)
    translate ||= :itself.to_proc
    case equipment
    when "machine"
      machine = [machine_type, equipment_name].compact.map(&translate).join(" ").presence || translate.call(EQUIPMENT["machine"])
      [machine, machine_brand].compact.join(" · ")
    when "free_weights"
      [equipment_name || EQUIPMENT["free_weights"], free_weight_machine].compact.map(&translate).join(" · ")
    end
  end

  def copy_equipment_from(source)
    ATTRIBUTES.each { |attribute| self[attribute] = source[attribute] }
  end

  private

  def normalize_equipment
    self.equipment = equipment.presence
    # A name of the kind left behind (a dumbbell, once the lift is a machine) does not stay.
    self.equipment_name = nil if persisted? && will_save_change_to_equipment? && !will_save_change_to_equipment_name?
    self.equipment_name = equipment ? equipment_name.to_s.squish.presence : nil
    self.free_weight_machine = equipment == "free_weights" ? free_weight_machine.to_s.squish.presence : nil
    self.machine_type = machine? ? machine_type.to_s.squish.presence : nil
    self.machine_brand = machine? ? machine_brand.to_s.squish.presence : nil
  end
end
