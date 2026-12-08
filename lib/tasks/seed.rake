# The base data of db/seeds/data.yml (see lib/seed_data.rb).
#
#   bin/rails seed:dump   adds the development database's data to the file, keeping what it had
#                         (SEED_USER, SEED_EMAIL, SEED_PASSWORD: one user, under placeholders)
#   bin/rails seed:load   creates what the file has and the database does not (db:seed does it too)
#   bin/rails seed:standard  creates the standard catalogue (db/seeds/standard.rb); runs on every deploy
namespace :seed do
  desc "Merge the database's users, plans and logged workouts into db/seeds/data.yml"
  task dump: :environment do
    mock = SeedData.mock_workouts_in_database
    puts "Note: #{mock} mock workouts are in the database; they are not written to the file." if mock.positive?
    counts = SeedData.dump(only: ENV.fetch("SEED_USER", nil), as: ENV.fetch("SEED_EMAIL", nil),
                           password: ENV.fetch("SEED_PASSWORD", nil))
    puts "#{SeedData::PATH.relative_path_from(Rails.root)}: #{SeedData.describe(counts)}"
  end

  # Runs on every Heroku deploy (Procfile's release): no users, only the shared catalogue.
  desc "Create the standard exercises, equipment and set tags the database does not have"
  task standard: :environment do
    load Rails.root.join("db/seeds/standard.rb")
  end

  desc "Create what db/seeds/data.yml has and the database does not"
  task load: :environment do
    puts "Loaded #{SeedData::PATH.relative_path_from(Rails.root)}: #{SeedData.describe(SeedData.load)}"
    puts "Users in the database:", SeedData.user_lines
  end
end
