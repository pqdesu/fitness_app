module SeedData
  # Finding or creating what the file names, by name: the equipment catalogue, an exercise of the
  # catalogue or of a user, and the equipment a lift or an exercise has (SeedData::Loader).
  module Catalogue
    private

    def find_or_create_equipment(item)
      with_portuguese_name(named(EquipmentItem.where(kind: item["kind"]), item["name"]), item) ||
        EquipmentItem.create!(item.slice("name", "kind", "name_pt"))
    end

    def find_or_create_tag(item)
      with_portuguese_name(named(SetTag.all, item["name"]), item) || SetTag.create!(item.slice("name", "name_pt"))
    end

    def find_or_create_exercise(scope, item)
      with_portuguese_name(named(scope, item["name"]), item) ||
        scope.create!(item.slice("name", "muscle_group", "unilateral", "name_pt").merge(equipment_attributes(item)))
    end

    # A Portuguese name the file has and the database lacks is added; one already there is kept.
    def with_portuguese_name(record, item)
      record&.tap { |found| found.update!(name_pt: item["name_pt"]) if found.name_pt.blank? && item["name_pt"].present? }
    end

    # A lift's or an exercise's equipment (Equipped::ATTRIBUTES), free weights when the file says none.
    def equipment_attributes(item)
      item.slice(*Equipped::ATTRIBUTES.map(&:to_s)).with_defaults("equipment" => "free_weights")
    end

    def named(scope, name)
      scope.where("LOWER(name) = ?", name.to_s.downcase).order(:id).first
    end
  end
end
