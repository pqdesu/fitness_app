# Names with symbols

## 1. Summary

A name typed by a user (a set tag, an exercise, an equipment item) now always shows exactly as it was typed, in English and in Portuguese, whatever symbols it has. The app's own names (Push, Chest, Machine…) are still translated.

All 251 tests pass, and the change was tried by hand in Chrome at phone width, in both languages.

## 2. Timeline

1. **2026-12-23, the owner** asked for this fix. The code was read and the problem confirmed on `master` (`ed8b531`) before anything was changed.
2. The plan was written and the owner approved it. The branch was created from `master`.
3. The tests were written first and seen to fail. Then the code was changed and they passed.
4. The full tests, the linter and the security scans were run, and the change was tried in Chrome on a temporary copy of the development database.
5. **2026-12-25, the owner:** "Finalize it". The checks were run again, this doc was written and the pull request opened.

## 3. Starting point

Names are saved in English and translated only when shown. For the app's fixed lists (workouts, muscle groups, kinds of equipment) the Portuguese is in `config/locales/names.pt-BR.yml`.

To find it, the code gave the saved name to `I18n.t`, both as the key to look for and as the text to fall back on. A saved name can also be a user's own words, and I18n has a syntax of its own for some symbols. A name with those symbols was therefore not treated as plain text, and the page could fail to open.

The same line was written out in six places: one helper and four models.

## 4. Changes

### One lookup for the fixed names

New `app/models/fixed_names.rb`:

```ruby
module FixedNames
  def self.text(name) = I18n.t(:names, default: {})[name.to_s.to_sym] || name
end
```

It reads the whole list of fixed names and looks for the name in it. A name that is not in the list comes back as it is. I18n is only ever asked for `:names`, never for something a user typed.

- `default: {}` is for English, which has no such list: names show as saved.
- `name.to_s` is for an empty name (`nil`), which a record can have while it is being checked.

### The six places use it

| Where | What it shows |
|---|---|
| `LiftsHelper#name_text` | every saved name on a page |
| `WorkoutExercise#not_already_on_day` | "… is already on this day" |
| `WorkoutLogExercise#not_already_in_log` | "… is already in this workout" |
| `Split#week_move_error` | "… is already logged this week" |
| `WorkoutLog#only_session_of_workout_that_day` | "already has a … workout logged" |
| `WorkoutLog#only_workout_of_its_split_that_day` | "… is already logged on …" |

Before and after, in `name_text`:

```diff
-    portuguese_names[name.downcase] || I18n.t(name, scope: :names, default: name)
+    portuguese_names[name.downcase] || FixedNames.text(name)
```

The last three only ever get names from the app's own lists. They were changed too, so that the old line is not left anywhere to be copied.

### CLAUDE.md

The "Language" line of the code map now says that the fixed lists are read by `FixedNames.text`, and that a saved name is never given to `I18n.t` as a key or a default.

## 5. Decisions

- **Fix the lookup, not the names.** Refusing some names when they are typed was rejected: names saved earlier would keep the problem, the list of symbols would have to follow I18n's syntax, and such names do no harm once they are plain text.
- **A small module of its own**, because the helper and four models need it. Leaving the line in six places was rejected.
- **The order in `name_text` is unchanged:** a record's own "Name in Portuguese" still comes before the fixed list.
- **No new text, no migration, no change to how pages look.**

## 6. How it works now

For a user reading in Portuguese, a saved name shows as, in this order:

1. the "Name in Portuguese" of the tag, exercise or equipment item with that name;
2. the app's own translation, if the name is in the fixed lists (`FixedNames.text`);
3. the name exactly as typed.

In English a name always shows as typed.

**To try it:** choose Português (Brasil) on the Account page, add a set tag whose name is only a symbol, and open an exercise. The tag is in the list under "Mostrar etiquetas". Delete it afterwards on the Tags page.

## 7. Tests and verification

Run again on 2026-12-25:

- `bin/rails test`: 251 runs, 3138 assertions, 0 failures, 0 errors, 0 skips.
- `bundle exec rubocop`: 60 files, no offenses.
- `bundle exec brakeman`: 0 warnings.
- `bundle exec bundler-audit check --update`: passed on 2026-12-23. On 2026-12-25 it reports advisories published in between for two gems. This branch does not change any gem; see section 9.

New tests, all seen to fail before the change:

- `language_flow_test.rb`: a tag, an exercise and an equipment item with symbols for a name show as typed on the exercise, split, workout day, Exercises, Tags and Equipment pages (two tests, one per name).
- `language_flow_test.rb`: adding such an exercise to a workout again gives the normal message, in both languages.
- `fixed_names_test.rb`: the lookup itself, with names from the lists, names with symbols, an ordinary name, an empty one and `nil`, in both languages.

By hand, in Chrome at 390 px, on a temporary copy of the development database (since deleted):

- created the tags, equipment and exercises through their forms, in English;
- switched to Portuguese; opened Home, Exercises, Tags, Equipment, the split and the workout day; planned the exercises from the picker; changed their equipment; logged tagged sets; opened History and the logged workout;
- deleted a tag and an equipment item in Portuguese, and opened the exercise that used the equipment;
- switched back to English and opened the main pages again.

Not verified: a real phone, and the live site.

## 8. Every file changed

Ten files.

**App**
- `app/models/fixed_names.rb` (new): the lookup.
- `app/helpers/lifts_helper.rb`: `name_text` uses it.
- `app/models/workout_exercise.rb`: the "already on this day" message uses it.
- `app/models/workout_log_exercise.rb`: the "already in this workout" message uses it.
- `app/models/split.rb`: the "already logged this week" message uses it.
- `app/models/workout_log.rb`: its two messages use it.

**Tests**
- `test/models/fixed_names_test.rb` (new): the lookup.
- `test/integration/language_flow_test.rb`: three tests added, none changed.

**Docs**
- `CLAUDE.md`: the Language line.
- `doc/names-with-symbols.md` (new): this doc.

No item in `Features.md` or `Issues.md` was moved, and no potential issue was added.

## 9. Known gaps

- CI's `security` job is expected to fail on this branch, because of the gem advisories in section 7. They are for a branch of their own, as was done in `update-trix-and-crass`.
