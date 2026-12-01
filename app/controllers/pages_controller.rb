class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  # Signed out it is the landing page; signed in, the Home page (see Dashboard): today's workout,
  # this week, the month and recent workouts. Opening the app opens it.
  def home
    return unless user_signed_in?

    @dashboard = Dashboard.new(current_user, Date.current)
    render :dashboard
  end

  # What was done in a month: the totals, each split's and each exercise's share. ?date= picks an
  # earlier month (any day of it); a later month, or a date that does not parse, is this month.
  def month
    today = Date.current
    @dashboard = Dashboard.new(current_user, today, month: [requested_date || today, today].min.beginning_of_month)
  end

  private

  def requested_date
    date = text_param(:date)
    Date.iso8601(date) if date.present?
  rescue Date::Error
    nil
  end
end
