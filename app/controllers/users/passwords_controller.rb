module Users
  # Devise's password reset, with a limit on how often one network address can ask for the email.
  class PasswordsController < Devise::PasswordsController
    rate_limit to: 5, within: 15.minutes, only: :create, with: -> { too_many_tries }
  end
end
