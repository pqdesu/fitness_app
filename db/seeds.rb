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

# The standard catalogue: shared exercises, equipment and set tags (also loaded on every deploy)
load Rails.root.join("db/seeds/standard.rb")

# The base data: users' plans and logged workouts, kept in db/seeds/data.yml (lib/seed_data.rb).
if SeedData::PATH.exist?
  puts "Base data: #{SeedData.describe(SeedData.load)}"
end

puts "Users in the database:", SeedData.user_lines
