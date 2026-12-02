# How a lift's sets and equipment are written and offered: weights ("80 kg", "10 kg + Bodyweight"),
# a set in one line, and the shared equipment names and set tags for the forms.
module LiftsHelper
  # "80 kg", or "Bodyweight" for a set without a weight. On a bodyweight set (bodyweight: true) the weight
  # is added or taken off, read as the unit wheel reads (owner, 2026-12-02): "10 kg + Bodyweight",
  # "10 kg − Bodyweight", with "BW" in place of "Bodyweight" on a phone and the whole unit quiet, so the
  # number leads; plain: true gives the long text alone, for a sentence (a confirm).
  def format_weight(weight, bodyweight: false, plain: false)
    return t("lifts_helper.bodyweight") if weight.nil? && !bodyweight
    return weight_with_unit(weight, plain) unless bodyweight

    word = plain ? t("lifts_helper.bodyweight") : bodyweight_word
    return word if weight.nil? || weight.zero?

    sign = weight.negative? ? "−" : "+"
    return "#{weight_text(weight.abs)} kg #{sign} #{word}" if plain

    unit = safe_join(["kg ", tag.span(sign, class: "weight-sign"), " ", word])
    safe_join([weight_text(weight.abs), " ", tag.span(unit, class: "unit")])
  end

  # "80 kg"; shown (not plain) the "kg" is a quieter .unit, so the number leads.
  def weight_with_unit(weight, plain)
    return "#{weight_text(weight)} kg" if plain

    safe_join([weight_text(weight), " ", tag.span("kg", class: "unit")])
  end

  # "Bodyweight", or "BW" on a phone, where the set table has little room.
  def bodyweight_word
    safe_join([tag.span(t("lifts_helper.bodyweight"), class: "d-none d-sm-inline"),
               tag.span(t("lifts_helper.bodyweight_short"), class: "d-sm-none")])
  end

  # The reps of a set as a wheel, which a phone shows as its native scroll (owner, 2026-12-02): 1 to 99,
  # and the set's own count when it is outside them (a failed attempt's 0).
  def reps_options(selected)
    options_for_select(((1..99).to_a | [selected].compact).sort, selected)
  end

  # A weight as typed: up to three decimals, without trailing zeros (80, 32.5, 1.125).
  def weight_number(weight)
    number_with_precision(weight, precision: 3, strip_insignificant_zeros: true)
  end

  # A weight to read, with thousands separated (1,234.125); weight_number is the plain one for fields.
  def weight_text(weight)
    number_with_delimiter(weight_number(weight))
  end

  # A set in one line: "80 kg × 8 reps", "Bodyweight + 10 kg × 8 reps".
  def weight_and_reps(set, plain: false)
    safe_join([format_weight(set.weight_used, bodyweight: set.bodyweight?, plain:),
               " × #{t('lifts_helper.reps', count: set.reps_completed)}"])
  end

  # What one logged exercise has done, for its chip: "3 sets", or for cardio its time, "30 min".
  def entry_done(entry)
    return t("lifts_helper.sets", count: entry.workout_sets.size) unless entry.cardio?

    seconds = entry.cardio_entries.sum(&:duration_seconds)
    seconds.positive? ? duration_text(seconds) : t("lifts_helper.no_time_yet")
  end

  # What was done: "3 sets", the time of cardio, "30 min", or both, "3 sets · 30 min".
  # Each part stays whole with its "·" (time_parts), so no line starts with a lone separator.
  def sets_and_time(sets, seconds)
    time_parts(sets_and_time_parts(sets, seconds))
  end

  def sets_and_time_parts(sets, seconds)
    parts = []
    parts << t("lifts_helper.sets", count: sets) if sets.positive? || !seconds.positive?
    parts << duration_text(seconds) if seconds.positive?
    parts
  end

  # What a logged workout holds, for lists: its counts, or "Timer only" (started, nothing logged)
  # or "Nothing logged" in place of "0 exercises · 0 sets".
  def empty_log_label(log) = t(log.started_at ? "lifts_helper.timer_only" : "lifts_helper.nothing_logged")

  # A logged workout's split, for Recent workouts and History: a plain chip for the active split, and
  # for another one a solid chip with the Splits icon that says so (owner, 2026-11-28).
  def split_chip(split, active_split)
    return tag.span(split.name, class: "chip", title: split.name) if split == active_split

    tag.span(safe_join([tag.i(class: "fa-solid fa-layer-group", aria: { hidden: true }), split.name]),
             class: "chip chip-split", title: split.name, aria: { label: t("lifts_helper.from_another_split", name: split.name) })
  end

  # A WorkoutSummary in one line: "2 exercises · 3 sets · 30 min".
  def summary_counts(summary)
    time_parts([t("lifts_helper.exercises", count: summary.exercises),
                *sets_and_time_parts(summary.sets, summary.cardio_seconds)])
  end

  # The names of a kind of equipment in the shared catalogue, read once per page (a split page
  # has an "Add exercises" form per day).
  def equipment_names(kind)
    (@equipment_names ||= EquipmentItem.order(:name).pluck(:kind, :name).group_by(&:first)).fetch(kind, []).map(&:last)
  end

  # The shared tags for sets, read once per page (each set and add-set form offers them), in the
  # order of their shown names.
  def set_tags
    @set_tags ||= SetTag.order(:name).sort_by { |tag| name_text(tag.name).downcase }
  end

  # A saved name in the reader's language. Names are saved in English, because the logic reads them
  # (Cardio, Legs and Lower, Warm-up), so they are only translated when shown: by the Portuguese name
  # an exercise, an equipment item or a set tag was given (name_pt), or for the app's fixed lists
  # (workouts, muscle groups, kinds of equipment) by config/locales/names.pt-BR.yml. Found by the
  # name itself, so a lift's copied name and a deleted exercise's name are translated too.
  def name_text(name)
    return name if name.blank? || I18n.locale == I18n.default_locale

    portuguese_names[name.downcase] || I18n.t(name, scope: :names, default: name)
  end

  # Equipped#equipment_label in the reader's language: "Halter", "Com anilhas Pec deck · Bull"; nil when not set.
  def equipment_text(lift)
    lift.equipment_label { |name| name_text(name) }
  end

  # A lift's equipment as a chip on its rows (owner, 2026-12-01), none when it is not set; cardio has
  # none, so it says "Cardio" as plain text.
  def equipment_chip(lift)
    text = equipment_text(lift)
    tag.span(text, class: lift.cardio? ? "text-muted small" : "chip") if text.present?
  end

  private

  # name (lower case) => Portuguese name, read once per page. The user's own exercises come last,
  # so their own name wins over a catalogue exercise of the same name.
  def portuguese_names
    @portuguese_names ||= begin
      scopes = [SetTag.all, EquipmentItem.all, Exercise.shared, current_user&.exercises].compact
      pairs = scopes.flat_map { |scope| scope.where.not(name_pt: nil).pluck(:name, :name_pt) }
      pairs.to_h { |name, name_pt| [name.downcase, name_pt] }
    end
  end
end
