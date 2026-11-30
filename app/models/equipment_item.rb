# The equipment catalogue an admin keeps: the free weights and the machines a lift is done on, and
# the types of machine. Users pick from it (shared/_equipment_fields); a lift stores the names.
class EquipmentItem < ApplicationRecord
  KINDS = { "free_weights" => "Free weights", "machine" => "Machines", "machine_type" => "Machine types" }.freeze

  normalizes :name, with: ->(name) { name.squish.presence }

  validates :name, presence: true, length: { maximum: 60 }, uniqueness: { scope: :kind, case_sensitive: false }

  # Its name in Portuguese, shown instead of the name to a user reading the app in Portuguese
  # (LiftsHelper#name_text); empty, the name shows as typed.
  normalizes :name_pt, with: ->(name) { name.squish.presence }
  validates :name_pt, length: { maximum: 60 }
  validates :kind, inclusion: { in: KINDS.keys, message: :not_listed }

  def self.names(kind)
    where(kind:).order(:name).pluck(:name)
  end
end
