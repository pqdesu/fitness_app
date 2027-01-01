require "test_helper"

# db/seeds.rb: which account the seed makes an admin.
class SeedsTest < ActiveSupport::TestCase
  ADMIN = { "ADMIN_EMAIL" => "owner@example.com", "ADMIN_PASSWORD" => "owner-secret" }.freeze

  # Runs the seed with only these variables set (nil removes one).
  def seed(variables, rails_env: "test")
    before = ENV.to_h.slice(*ADMIN.keys)
    ADMIN.each_key { |name| ENV[name] = variables[name] }
    Rails.env = rails_env
    capture_io { load Rails.root.join("db/seeds.rb") }
  ensure
    Rails.env = "test"
    ADMIN.each_key { |name| ENV[name] = before[name] }
  end

  test "the seed creates the admin, and a second run changes nothing" do
    seed(ADMIN)
    admin = User.find_by!(email: "owner@example.com")
    assert admin.admin?
    assert admin.valid_password?("owner-secret")

    assert_no_difference("User.count") do
      seed({ "ADMIN_EMAIL" => " Owner@Example.com ", "ADMIN_PASSWORD" => "another-secret" })
    end
    assert_equal admin.attributes, User.find(admin.id).attributes
  end

  test "an account that already has the admin's email is not made an admin" do
    user = User.create!(email: "owner@example.com", password: "their-secret")
    before = user.reload.attributes

    error = assert_raises(RuntimeError) { seed(ADMIN) }
    assert_match "owner@example.com already has an account that is not an admin", error.message
    assert_equal before, User.sole.attributes
    assert_not User.sole.admin?
  end

  test "in production the seed needs the admin's email and password" do
    ADMIN.each_key do |missing|
      error = assert_raises(RuntimeError) { seed(ADMIN.except(missing), rails_env: "production") }
      assert_match "Set #{missing}", error.message
    end
    assert_equal 0, User.count
  end
end
