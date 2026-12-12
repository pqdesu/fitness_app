class ExercisesController < ApplicationController
  include ExercisePicker

  # Every user adds to the shared catalogue or to their own exercises, and edits both; only an
  # admin deletes a shared exercise (owner, 2026-12-01).
  before_action :set_exercise, only: [:edit, :update, :destroy]
  before_action :set_return_day, only: [:edit, :update]

  def index
    # The whole catalogue, not paged: its muscle groups fold, so a group is never cut across pages (owner, 2026-12-12).
    @exercises = Exercise.visible_to(current_user).order(:muscle_group, :name, :id).to_a
    @usage = WorkoutExercise.where(exercise_id: @exercises.map(&:id)).group(:exercise_id).count
  end

  def new
    @exercise = Exercise.new
    @shared = true
  end

  def create
    @exercise = Exercise.new(exercise_params)
    @shared = shared_exercise_requested?
    @exercise.user = current_user unless @shared

    if @exercise.save
      redirect_to exercises_path,
                  notice: t("flash.exercises.create.#{@shared ? 'added_to_catalogue' : 'added_to_own'}",
                            name: helpers.name_text(@exercise.name))
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @exercise.update(exercise_params)
      follow_equipment_on_own_plans
      redirect_to (@return_to || @return_day || exercises_path),
                  notice: t("flash.exercises.update.updated", name: helpers.name_text(@exercise.name))
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Back to the page it was deleted from: the Exercises page, or one with the "Add exercises" modal.
  def destroy
    if @exercise.destroy
      redirect_back_or_to exercises_path, notice: t("flash.exercises.destroy.deleted", name: helpers.name_text(@exercise.name)),
                                          status: :see_other
    else
      alert = t("flash.exercises.destroy.not_deleted", name: helpers.name_text(@exercise.name), error: errors_of(@exercise))
      redirect_back_or_to exercises_path, alert:, status: :see_other
    end
  end

  private

  def set_exercise
    scope = action_name == "destroy" && !current_user.admin? ? current_user.exercises : Exercise.visible_to(current_user)
    @exercise = scope.find(params[:id])
  end

  # The page the edit was opened from, to go back to: a workout day (workout_day_id), or the exercise
  # page or a logged workout (return_to, a path of this app only: url_from refuses another host).
  def set_return_day
    @return_day = current_user.workout_days.find_by(id: params[:workout_day_id]) if params[:workout_day_id].present?
    @return_to = url_from(params[:return_to])
  end

  # A new equipment reaches the user's own plans with this exercise (owner, 2026-12-01); logged
  # workouts keep what was used, and other users' plans stay theirs.
  def follow_equipment_on_own_plans
    return unless @exercise.saved_changes.keys.intersect?(Equipped::ATTRIBUTES.map(&:to_s))

    current_user.workout_exercises.where(exercise: @exercise).update_all(@exercise.slice(*Equipped::ATTRIBUTES))
  end

  def exercise_params
    params.expect(exercise: [:name, :name_pt, :muscle_group, :unilateral, *Equipped::ATTRIBUTES])
  end
end
