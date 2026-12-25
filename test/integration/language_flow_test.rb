require "test_helper"

# The app in English or in Brazilian Portuguese, chosen on the Account page (owner, 2026-12-01).
class LanguageFlowTest < FlowTest
  setup do
    travel_to Time.zone.local(2026, 12, 1, 12) # a Tuesday
    @bench.update!(name_pt: "Supino reto")
    @split = @user.splits.create!(name: "PPL")
    @push = @split.workout_days.create!(day: "Push", weekday: 2)
    @planned = @push.workout_exercises.create!(exercise: @bench)
  end

  def choose(locale)
    patch preferences_path, params: { user: { locale: } }
  end

  test "English is the default, and the Account page switches to Portuguese" do
    sign_in @user
    get root_path
    assert_select "html[lang=en]"
    assert_select ".today-date", "Tue 1 Dec"
    assert_select "h1", "Push day"

    get edit_user_registration_path
    assert_select "input[type=radio][name='user[locale]'][value=en][checked]"
    assert_select "input[type=radio][name='user[locale]'][value=pt-BR]:not([checked])"
    choose "pt-BR"
    assert_equal "pt-BR", @user.reload.locale
    assert_redirected_to edit_user_registration_path
    # said in the language just chosen
    assert_equal "Salvo.", flash[:notice]
    follow_redirect!
    assert_select "html[lang=pt-BR]"
    assert_select "input[type=radio][name='user[locale]'][value=pt-BR][checked]"

    get root_path
    assert_select ".today-date", "ter 1 dez"
    assert_select "h1", "Dia de Empurrar"

    choose "en"
    assert_equal "Saved.", flash[:notice]
    get root_path
    assert_select ".today-date", "Tue 1 Dec"
    assert_select "h1", "Push day"
  end

  test "an unknown language is refused" do
    sign_in @user
    choose "fr"
    assert_equal "en", @user.reload.locale
    assert flash[:alert].present?
  end

  test "saved names show in Portuguese and stay English in the database" do
    @user.update!(locale: "pt-BR")
    sign_in @user
    get workout_day_path(@push, date: Date.current)
    # a fixed list's name (the workout) and the catalogue's own Portuguese name (the exercise)
    assert_select "h1", "Empurrar"
    assert_select ".row-title", "Supino reto"

    # a name with no Portuguese name shows as typed
    @bench.update!(name_pt: nil)
    get workout_day_path(@push, date: Date.current)
    assert_select ".row-title", "Bench press"

    @planned.entry_on!(Date.current).workout_sets.create!(reps_completed: 8, weight_used: "1125.5")
    log = @user.workout_logs.sole
    assert_equal "Push", log.workout
    assert_equal "Bench press", log.workout_log_exercises.sole.name
    # weights read the Brazilian way
    get workout_log_exercise_path(log.workout_log_exercises.sole)
    assert_match "1.125,5", response.body
  end

  # I18n reads "." and "%{scope}" as its own syntax; as names they are only text.
  [".", "%{scope}"].each do |name|
    test "a tag, an exercise and equipment named #{name} show as typed in Portuguese" do
      SetTag.create!(name:)
      EquipmentItem.create!(name:, kind: "free_weights")
      exercise = Exercise.create!(name:)
      planned = @push.workout_exercises.create!(exercise:, equipment: "free_weights", equipment_name: name)
      @user.update!(locale: "pt-BR")
      sign_in @user
      [workout_exercise_path(planned, date: Date.current), split_path(@split), workout_day_path(@push, date: Date.current),
       exercises_path, admin_set_tags_path, admin_equipment_items_path].each do |path|
        get path
        assert_response :success, path
        assert css_select("main *").any? { |element| element.text.strip == name }, "#{name} is not shown on #{path}"
      end
    end
  end

  test "adding an exercise named %{scope} again gives the normal message, in both languages" do
    exercise = Exercise.create!(name: "%{scope}")
    @push.workout_exercises.create!(exercise:)
    sign_in @user
    add = -> { post workout_day_workout_log_exercises_path(@push), params: { date: Date.current, exercise_ids: [exercise.id] } }
    add.call
    { "en" => ["%{scope} is already in this workout", "%{scope} is already on this day"],
      "pt-BR" => ["%{scope} já está neste treino", "%{scope} já está neste dia"] }.each do |locale, (in_workout, on_day)|
      choose locale
      add.call
      assert_includes flash[:alert], in_workout
      I18n.with_locale(locale) do
        assert_equal [on_day], @push.workout_exercises.create(exercise:).errors[:base]
      end
    end
  end

  test "every page opens in Portuguese, with no text missing" do
    @user.update!(locale: "pt-BR")
    entry = @planned.entry_on!(Date.current)
    entry.workout_sets.create!(reps_completed: 8, weight_used: 60)
    log = entry.workout_log
    sign_in @user
    [root_path, dashboard_month_path, splits_path, split_path(@split), new_split_path,
     new_split_workout_day_path(@split, weekday: 3), edit_workout_day_path(@push),
     workout_day_path(@push, date: Date.current), workout_exercise_path(@planned, date: Date.current),
     workout_logs_path, workout_log_path(log), workout_log_exercise_path(entry),
     new_workout_log_path(workout: WorkoutLog::CARDIO), exercises_path, new_exercise_path,
     edit_user_registration_path, admin_set_tags_path, admin_equipment_items_path].each do |path|
      get path
      assert_response :success, path
      assert_select "html[lang=pt-BR]"
    end

    @admin.update!(locale: "pt-BR")
    sign_in @admin
    get admin_users_path
    assert_response :success
  end

  test "signed out, the pages keep the language of the last user of this browser" do
    @user.update!(locale: "pt-BR")
    sign_in @user
    get root_path
    sign_out @user

    get new_user_session_path
    assert_select "html[lang=pt-BR]"
    get new_user_password_path
    assert_select "html[lang=pt-BR]"

    # another user reads the app in their own language on the same browser
    sign_in @admin
    get root_path
    assert_select "html[lang=en]"
  end
end
