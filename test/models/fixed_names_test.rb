require "test_helper"

class FixedNamesTest < ActiveSupport::TestCase
  test "a name of the app's lists is translated, and any other comes back as it is" do
    as_typed = [nil, "", ".", "a.b", "%{scope}", "%{default}", "Bench press"]
    I18n.with_locale(:"pt-BR") do
      assert_equal ["Pernas", "Corpo inteiro"], ["Legs", "Full Body"].map { |name| FixedNames.text(name) }
      assert_equal as_typed, as_typed.map { |name| FixedNames.text(name) }
    end
    I18n.with_locale(:en) do
      assert_equal ["Legs", *as_typed], ["Legs", *as_typed].map { |name| FixedNames.text(name) }
    end
  end
end
