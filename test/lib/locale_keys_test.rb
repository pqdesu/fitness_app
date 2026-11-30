require "test_helper"

# Every text of the app is in English and in Brazilian Portuguese: each config/locales/<area>.en.yml
# has a <area>.pt-BR.yml with the same keys, and the other way round (owner, 2026-12-01).
class LocaleKeysTest < ActiveSupport::TestCase
  DIR = Rails.root.join("config/locales")
  # devise.en.yml is Devise's own English, whose Portuguese comes from devise-i18n; names.pt-BR.yml
  # translates saved English names, which English shows as saved.
  ENGLISH_ONLY = %w[devise.en.yml].freeze
  PORTUGUESE_ONLY = %w[names.pt-BR.yml].freeze

  def keys(file, locale)
    flatten(YAML.load_file(file).fetch(locale))
  end

  def flatten(hash, prefix = nil)
    hash.flat_map do |key, value|
      path = [prefix, key].compact.join(".")
      value.is_a?(Hash) ? flatten(value, path) : [path]
    end
  end

  test "each English locale file has a Portuguese one with the same keys" do
    english = DIR.glob("**/*.en.yml").reject { |file| ENGLISH_ONLY.include?(file.basename.to_s) }
    assert english.any?
    english.each do |file|
      portuguese = file.sub(/\.en\.yml\z/, ".pt-BR.yml")
      assert portuguese.exist?, "#{portuguese.relative_path_from(DIR)} is missing"
      en_keys = keys(file, "en")
      pt_keys = keys(portuguese, "pt-BR")
      assert_empty en_keys - pt_keys, "in #{file.basename} but not in Portuguese"
      assert_empty pt_keys - en_keys, "in #{portuguese.basename} but not in English"
    end
  end

  test "each Portuguese locale file has an English one" do
    DIR.glob("**/*.pt-BR.yml").reject { |file| PORTUGUESE_ONLY.include?(file.basename.to_s) }.each do |file|
      assert file.sub(/\.pt-BR\.yml\z/, ".en.yml").exist?, "#{file.basename} has no English file"
    end
  end
end
