# The app's fixed lists (workouts, muscle groups, kinds of equipment) in the reader's language, from
# config/locales/names.pt-BR.yml; any other name comes back as it is. A name may be a user's own words,
# so it is only looked up in that list: as an I18n key or default, "." or "%{scope}" would be read as syntax.
module FixedNames
  def self.text(name) = I18n.t(:names, default: {})[name.to_s.to_sym] || name
end
