class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from Pundit::NotAuthorizedError, with: :forbidden

  helper_method :can_do_tasks?
  # The household named at the foot of the sidebar on a computer.
  helper_method :current_household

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

  # The inventory of Maison: its page, and on a computer the column beside the lists it leads to.
  def house_inventory(household)
    HouseInventoryQuery.new(
      plants: policy_scope(Plant),
      equipment: policy_scope(Equipment),
      tasks: policy_scope(Task),
      infos: policy_scope(HouseholdInfo)
    ).call(household:, with_analyses: policy(household).manage?)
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
