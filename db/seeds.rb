# Idempotent: safe to run more than once.

# Admin account. Set ADMIN_EMAIL and ADMIN_PASSWORD; the defaults are for local development only.
admin_email, admin_password = { "ADMIN_EMAIL" => "admin@example.com", "ADMIN_PASSWORD" => "admin123456" }.map do |name, default|
  ENV.fetch(name) { Rails.env.production? ? raise("Set #{name} to seed the admin user") : default }
end

# Only an account created here becomes an admin: one that already has this email may be someone else's.
admin = User.find_for_authentication(email: admin_email) ||
        User.create!(email: admin_email, password: admin_password, admin: true)
unless admin.admin?
  raise "#{admin.email} already has an account that is not an admin, and it was not changed. If it is yours, " \
        "make it an admin from the Users page, or in bin/rails console: User.find(#{admin.id}).update!(admin: true)"
end
puts "Admin user: #{admin.email}"

# The standard catalogue: shared exercises, equipment and set tags (also loaded on every deploy)
load Rails.root.join("db/seeds/standard.rb")

# The base data: users' plans and logged workouts, kept in db/seeds/data.yml (lib/seed_data.rb).
if SeedData::PATH.exist?
  puts "Base data: #{SeedData.describe(SeedData.load)}"
end

puts "Users in the database:", SeedData.user_lines
