# The standard catalogue every install starts with: shared exercises, equipment and set tags.
# Loaded by db/seeds.rb and, on every Heroku deploy, by `bin/rails seed:standard` (Procfile).
# Idempotent: a name is matched ignoring case; what is missing is created, a missing Portuguese
# name (name_pt) is added, and nothing that exists is written over or deleted.

# Finds the record of that name in scope, or creates it; adds its Portuguese name when it has none.
standard = lambda do |scope, name, name_pt, **attributes|
  record = scope.where("LOWER(name) = ?", name.downcase).order(:id).first || scope.create!(name:, **attributes)
  record.update!(name_pt:) if record.name_pt.blank?
end

# Exercises of the shared catalogue (user_id nil): what users can select instead of typing a name
[
  ["Bench press", "Chest", "Supino reto"],
  ["Incline dumbbell press", "Chest", "Supino inclinado com halteres"],
  ["Overhead press", "Shoulders", "Desenvolvimento"],
  ["Lateral raise", "Shoulders", "Elevação lateral"],
  ["Triceps pushdown", "Triceps", "Tríceps na polia"],
  ["Pull-up", "Back", "Barra fixa"],
  ["Barbell row", "Back", "Remada curvada"],
  ["Lat pulldown", "Back", "Puxada alta"],
  ["Barbell curl", "Biceps", "Rosca direta"],
  ["Squat", "Legs", "Agachamento"],
  ["Romanian deadlift", "Legs", "Levantamento terra romeno"],
  ["Leg press", "Legs", "Leg press"],
  ["Calf raise", "Legs", "Elevação de panturrilha"],
  ["Plank", "Core", "Prancha"],
  # Cardio is logged as incline, speed and time instead of weight and reps
  ["Treadmill", "Cardio", "Esteira"],
  ["Stationary bike", "Cardio", "Bicicleta ergométrica"],
  ["Stair climber", "Cardio", "Escada"],
  ["Elliptical", "Cardio", "Elíptico"]
].each do |name, muscle_group, name_pt|
  standard.(Exercise.where(user_id: nil), name, name_pt, muscle_group:)
end

# Equipment: what users pick for a lift (every user adds more on /admin/equipment)
{
  "free_weights" => { "Dumbbell" => "Halter", "Kettlebell" => "Kettlebell", "Barbell" => "Barra",
                      "Straight Bar" => "Barra reta", "W Bar" => "Barra W", "EZ bar" => "Barra EZ",
                      "Weight plate" => "Anilha" },
  # The machines free weights are used on (owner, 2026-12-01): "Dumbbell · Bench".
  "free_weight_machine" => { "Bench" => "Banco", "Squat rack" => "Rack de agachamento" },
  "machine" => { "Chest press" => "Supino máquina", "Pec deck" => "Voador",
                 "Shoulder press" => "Desenvolvimento máquina", "Lat pulldown" => "Puxada", "Seated row" => "Remada sentada",
                 "Leg press" => "Leg press", "Leg extension" => "Cadeira extensora", "Leg curl" => "Mesa flexora",
                 "Hack squat" => "Hack", "Crossover" => "Crossover", "Preacher curl" => "Rosca Scott" },
  "machine_type" => { "Plate loaded" => "Com anilhas", "Pin loaded" => "Com placas", "Smith" => "Smith", "Cable" => "Polia" }
}.each do |kind, names|
  names.each { |name, name_pt| standard.(EquipmentItem.where(kind:), name, name_pt) }
end

# Set tags (every user adds more on /admin/tags). Warm-up keeps its name: SetTag#warm_up? reads it.
{ "Warm-up" => "Aquecimento", "Superset" => "Bi-set", "1 Partial" => "1 parcial", "2 Partials" => "2 parciais",
  "Assisted" => "Assistida", "Drop set" => "Drop set" }.each do |name, name_pt|
  standard.(SetTag.all, name, name_pt)
end

puts "Standard catalogue: #{Exercise.where(user_id: nil).count} shared exercises, " \
     "#{EquipmentItem.count} equipment, #{SetTag.count} set tags"
