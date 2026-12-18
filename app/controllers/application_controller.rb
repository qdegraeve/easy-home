class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from Pundit::NotAuthorizedError, with: :forbidden

  around_action :use_household_time_zone

  helper_method :can_do_tasks?
  # What the user sees of the sections (SectionsHelper).
  helper_method :current_household

  private

  def pundit_user
    Current.user
  end

  # "Today", the late tasks and the reminders follow the time zone of the current household (ADR 0033); the time zone
  # of the application outside a household. After the authentication, which may stop the request first.
  def use_household_time_zone(&)
    time_zone = current_household&.time_zone if authenticated?
    Time.use_zone(time_zone || Time.zone, &)
  end

  # A task of another household is done or postponed on the day of its own household (ADR 0033). Within
  # use_household_time_zone, which restores the zone at the end of the request.
  def use_time_zone_of!(household)
    Time.zone = household.time_zone
  end

  # Current household stored in the session; otherwise the user's first household. nil when they have none.
  def current_household
    return @current_household if defined?(@current_household)

    households = policy_scope(Household)
    @current_household = households.find_by(id: session[:household_id]) || households.order(:name, :id).first
  end

  # Whether the user may do the tasks of this household (TaskPolicy#record_done?): everyone in it but a read-only guest
  # (ADR 0024). The views hide "Fait", "Reporter" and "Annuler" otherwise. One query per request.
  def can_do_tasks?(household_id)
    @read_only_household_ids ||= Current.user ? Current.user.household_members.read_only.pluck(:household_id) : []
    !@read_only_household_ids.include?(household_id)
  end

  # The comments of a plant or an equipment, newest first, with the task each was written from (ADR 0026).
  def comments_of(subject)
    policy_scope(Comment).where(subject:).newest_first
      .includes(:author, :task, :subject, photo: { image_attachment: :blob }).to_a
  end

  def forbidden
    head :forbidden
  end
end
