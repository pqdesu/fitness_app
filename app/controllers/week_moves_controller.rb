# Moves a workout of a split to another weekday for this week only (see WorkoutDayMove).
# The split's plan is not changed. It returns to the page it was sent from: the dashboard or Today.
class WeekMovesController < ApplicationController
  before_action :set_split

  # workout_day_id goes to weekday (today or later this week). With open, the workout day is
  # opened afterwards: that is "Move to today" on a rest day, where the next step is to train it.
  def create
    day = @split.workout_days.find_by(id: params[:workout_day_id])
    weekday = Integer(params[:weekday], exception: false)
    today = Date.current
    error = day ? @split.week_move_error(day, weekday, today) : t("flash.week_moves.create.choose_workout")
    return redirect_back_or_to(root_path, alert: t("flash.week_moves.create.not_moved", error:)) if error

    from = @split.week_plan(today).key(day)
    other = @split.move_for_week!(day, weekday, today)
    day_names = I18n.t("date.day_names")
    notice = if other && from
      t("flash.week_moves.create.moved_swap", day: helpers.name_text(day.day), weekday: day_names[weekday],
                                              other: helpers.name_text(other.day), from: day_names[from])
    else
      t("flash.week_moves.create.moved", day: helpers.name_text(day.day), weekday: day_names[weekday])
    end
    return redirect_to(workout_day_path(day), notice:) if params[:open].present?

    redirect_back_or_to root_path, notice:
  end

  # Back to the plan for this week.
  def destroy
    @split.clear_week_moves(Date.current)
    kept = @split.week_plan(Date.current).reject { |weekday, day| weekday == day.weekday }
    notice = if kept.any?
      stays = kept.map do |weekday, day|
        t("flash.week_moves.destroy.stays", day: helpers.name_text(day.day), weekday: I18n.t("date.day_names")[weekday])
      end
      # The one it swapped with stays too, so the reason is the rule, not "it was trained".
      t("flash.week_moves.destroy.back_to_plan_kept", stays: stays.to_sentence)
    else
      t("flash.week_moves.destroy.back_to_plan")
    end
    redirect_back_or_to root_path, notice:, status: :see_other
  end

  private

  def set_split
    @split = current_user.splits.find(params[:split_id])
  end
end
