class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from Pundit::NotAuthorizedError, with: :forbidden

  helper_method :can_do_tasks?

  private

  def pundit_user
    Current.user
  end

  # Current household stored in the session; otherwise the user's first household. nil when they have none.
  def current_household
    households = policy_scope(Household)
    households.find_by(id: session[:household_id]) || households.order(:name, :id).first
  end

  # Whether the user may do the tasks of this household (TaskPolicy#record_done?): everyone in it but a read-only guest
  # (ADR 0024). The views hide "Fait", "Reporter" and "Annuler" otherwise. One query per request.
  def can_do_tasks?(household_id)
    @read_only_household_ids ||= Current.user ? Current.user.household_members.read_only.pluck(:household_id) : []
    !@read_only_household_ids.include?(household_id)
  end

  def forbidden
    head :forbidden
  end
end
