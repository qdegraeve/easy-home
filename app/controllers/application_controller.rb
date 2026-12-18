class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from Pundit::NotAuthorizedError, with: :forbidden

  helper_method :can_do_tasks?
  # What the user sees of the sections (SectionsHelper).
  helper_method :current_household

  private

  def pundit_user
    Current.user
  end

  # Current household stored in the session; otherwise the user's first household. nil when they have none.
  def current_household
    return @current_household if @current_household

    households = policy_scope(Household)
    @current_household = households.find_by(id: session[:household_id]) || households.order(:name, :id).first
  end

  # Makes this household the active one. Never for a prefetched request: nobody asked for it.
  def switch_household!(household)
    return if prefetch_request?

    session[:household_id] = household.id
    @current_household = nil
  end

  # A task, a plant or an equipment of another household of the account, opened (from a notification, a link, the
  # history): that household becomes the active one, and the page says so with a way back (ADR 0033). The message
  # carries the household left, nothing else is kept. Nothing for a household already active, nor for a prefetch.
  def follow_household_of!(record)
    previous = current_household
    return if prefetch_request? || previous.nil? || record.household_id == previous.id

    household = policy_scope(Household).find_by(id: record.household_id)
    return unless household

    switch_household!(household)
    flash.now[:notice] = t("households.followed.message", name: household.name)
    flash.now[:previous_household_id] = previous.id
    flash.now[:previous_household_name] = previous.name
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
