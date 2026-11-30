# The account settings that need no password (the timer, the warm-up tag, the language): saved
# straight from the Account page.
class PreferencesController < ApplicationController
  def update
    if current_user.update(params.expect(user: [:timer_auto_start, :auto_warm_up, :locale]))
      # In the language just chosen: this request started in the one before.
      redirect_to edit_user_registration_path, notice: t(".saved", locale: current_user.locale)
    else
      redirect_to edit_user_registration_path, alert: errors_of(current_user)
    end
  end
end
