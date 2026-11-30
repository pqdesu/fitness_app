module Admin
  # The admin's page of accounts: who is an admin, and removing an account.
  # An admin cannot change or delete their own account here, so there is always one admin left.
  class UsersController < ApplicationController
    include Paginated

    before_action :require_admin!
    before_action :set_user, only: [:update, :destroy]

    def index
      @users = paginate(User.order(:email), per: 30)
      @logs = WorkoutLog.where(user_id: @users.map(&:id)).group(:user_id).count
    end

    # Makes the user an admin, or a regular user again.
    def update
      @user.update!(admin: params[:admin] == "true")
      message = @user.admin? ? "now_admin" : "no_longer_admin"
      redirect_to admin_users_path, status: :see_other,
                                    notice: t("flash.admin.users.update.#{message}", email: @user.email)
    end

    def destroy
      @user.destroy!
      redirect_to admin_users_path, status: :see_other,
                                    notice: t("flash.admin.users.destroy.deleted", email: @user.email)
    end

    private

    def set_user
      @user = User.find(params[:id])
      return unless @user == current_user

      redirect_to admin_users_path, status: :see_other,
                                    alert: t("flash.admin.users.set_user.own_account")
    end
  end
end
