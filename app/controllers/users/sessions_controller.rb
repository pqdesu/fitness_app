module Users
  # Devise's sign-in, with a limit on how often one network address can try.
  class SessionsController < Devise::SessionsController
    # prepend: switch_locale calls current_user, which already checks the password and counts a wrong
    # one, so the limits must run before it. Prepended limits run in reverse order: the address one first.
    # shortcut: counts are kept in this server's cache, so they are per dyno; use a shared cache store
    # if there is ever more than one.
    rate_limit to: 8, within: 15.minutes, only: :create, prepend: true, name: "email",
               by: -> { address_and_email }, with: -> { too_many_tries }
    rate_limit to: 30, within: 15.minutes, only: :create, prepend: true, name: "address",
               with: -> { too_many_tries }

    private

    # The email cleaned as Devise does it. A request can send user or user[email] as something else.
    def address_and_email
      user = params[:user]
      email = user[:email] if user.respond_to?(:key?)
      "#{request.remote_ip}:#{email.to_s.strip.downcase}"
    end
  end
end
