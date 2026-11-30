class ExercisesController < ApplicationController
  include ExercisePicker
  include Paginated

  # Every user adds to the shared catalogue or to their own exercises, and edits both; only an
  # admin deletes a shared exercise (owner, 2026-12-01).
  before_action :set_exercise, only: [:edit, :update, :destroy]
  before_action :set_return_day, only: [:edit, :update]

  def index
    @exercises = paginate(Exercise.visible_to(current_user).order(:muscle_group, :name, :id), per: 30)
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
      redirect_to exercises_path, notice: "#{@exercise.name} added to #{@shared ? 'the catalogue' : 'your own exercises'}."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @exercise.update(exercise_params)
      redirect_to (@return_day || exercises_path), notice: "#{@exercise.name} updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Back to the page it was deleted from: the Exercises page, or one with the "Add exercises" modal.
  def destroy
    if @exercise.destroy
      redirect_back_or_to exercises_path, notice: "#{@exercise.name} deleted.", status: :see_other
    else
      redirect_back_or_to exercises_path, alert: "#{@exercise.name} was not deleted: #{errors_of(@exercise)}", status: :see_other
    end
  end

  private

  def set_exercise
    scope = action_name == "destroy" && !current_user.admin? ? current_user.exercises : Exercise.visible_to(current_user)
    @exercise = scope.find(params[:id])
  end

  # The workout day the edit was opened from (an admin renames an exercise there), to go back to.
  def set_return_day
    @return_day = current_user.workout_days.find_by(id: params[:workout_day_id]) if params[:workout_day_id].present?
  end

  def exercise_params
    params.expect(exercise: [:name, :muscle_group, :unilateral, *Equipped::ATTRIBUTES])
  end
end
