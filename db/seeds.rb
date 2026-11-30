# Idempotent: safe to run more than once.

# Admin account. Override with ADMIN_EMAIL / ADMIN_PASSWORD; the defaults are for local development only.
admin_email = ENV.fetch("ADMIN_EMAIL", "admin@example.com")
admin_password = ENV.fetch("ADMIN_PASSWORD") do
  raise "Set ADMIN_PASSWORD to seed the admin user" if Rails.env.production?

  "admin123456"
end

admin = User.find_or_initialize_by(email: admin_email)
admin.password = admin_password if admin.new_record?
admin.admin = true
admin.save!
puts "Admin user: #{admin.email}"

# Starter exercise catalogue: what users can select instead of typing a name. The third name is
# the Portuguese one (name_pt), added where it is missing and never written over.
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
  exercise = Exercise.find_or_create_by!(name: name) do |new_exercise|
    new_exercise.muscle_group = muscle_group
  end
  exercise.update!(name_pt:) if exercise.name_pt.blank?
end
puts "Exercises in catalogue: #{Exercise.count}"

# Starter equipment catalogue: what users pick for a lift (every user adds more on /admin/equipment),
# each with its Portuguese name
{
  "free_weights" => { "Dumbbell" => "Halter", "Barbell" => "Barra", "Kettlebell" => "Kettlebell", "EZ bar" => "Barra W",
                      "Weight plate" => "Anilha" },
  "machine" => { "Smith machine" => "Smith", "Chest press" => "Supino máquina", "Pec deck" => "Voador",
                 "Shoulder press" => "Desenvolvimento máquina", "Lat pulldown" => "Puxada", "Seated row" => "Remada sentada",
                 "Leg press" => "Leg press", "Leg extension" => "Cadeira extensora", "Leg curl" => "Mesa flexora",
                 "Hack squat" => "Hack", "Cable crossover" => "Crossover" },
  "machine_type" => { "Plate loaded" => "Com anilhas", "Pin loaded" => "Com placas", "Cable" => "Polia" }
}.each do |kind, names|
  names.each do |name, name_pt|
    item = EquipmentItem.where(kind:).where("LOWER(name) = ?", name.downcase).first || EquipmentItem.create!(kind:, name:)
    item.update!(name_pt:) if item.name_pt.blank?
  end
end
puts "Equipment in catalogue: #{EquipmentItem.count}"

# Starter set tags (every user adds more on /admin/tags), each with its Portuguese name
{ "Warm-up" => "Aquecimento", "Assisted" => "Assistida", "Drop set" => "Drop set" }.each do |name, name_pt|
  tag = SetTag.where("LOWER(name) = ?", name.downcase).first || SetTag.create!(name:)
  tag.update!(name_pt:) if tag.name_pt.blank?
end
puts "Set tags: #{SetTag.count}"

# The base data: users' plans and logged workouts, kept in db/seeds/data.yml (lib/seed_data.rb).
if SeedData::PATH.exist?
  puts "Base data: #{SeedData.describe(SeedData.load)}"
end
