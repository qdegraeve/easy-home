class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit(
    to: 10,
    within: 3.minutes,
    only: :create,
    with: -> { redirect_to new_session_path, alert: t(".rate_limited") }
  )

  def new
  end

  def create
    user = User.authenticate_by(params.permit(:email, :password))
    if user&.disabled?
      redirect_to new_session_path, alert: t(".disabled")
    elsif user
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: t(".alert")
    end
  end

  # return_to: back to an invitation link opened with another account, signed out (ADR 0024).
  def destroy
    terminate_session
    redirect_to helpers.safe_return_path(params[:return_to]) || new_session_path, status: :see_other
  end
end
