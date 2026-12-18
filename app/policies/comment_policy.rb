# Comments (ADR 0026): seen by whoever sees their subject (a plant, an equipment, a task of the house, a recipe: its
# notes, which RecipePolicy keeps from guests but those given the kitchen); written by whoever sees it and may do the
# tasks of its household (managers, members and guests during their period, not a read-only guest, ADR 0024), never
# on an archived plant or a stopped task. Each one edits and deletes their own while they may still write (a guest
# turned read-only keeps them as they are); a manager deletes any of the household.
class CommentPolicy < ApplicationPolicy
  def show?
    subject_visible?
  end

  def create?
    subject_visible? && !record.subject.archived? && household_policy.do_tasks?
  end

  def new?
    create?
  end

  def update?
    author? && subject_visible? && household_policy.do_tasks?
  end

  def edit?
    update?
  end

  def destroy?
    subject_visible? && ((author? && household_policy.do_tasks?) || household_policy.update?)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user

      guest_view = GuestVisibilityQuery.new(user)
      scope.where(household_id: managed_household_ids)
        .or(scope.where(subject_type: "Recipe", household_id: guest_view.kitchen_household_ids))
        .or(scope.where(subject_type: "Plant", subject_id: guest_view.subjects(Plant).select(:id)))
        .or(scope.where(subject_type: "Equipment", subject_id: guest_view.subjects(Equipment).select(:id)))
        .or(scope.where(subject_type: "Task", subject_id: guest_view.tasks.select(:id)))
    end
  end

  private

  def subject_visible?
    return false unless user && record.subject && Comment::SUBJECT_TYPES.include?(record.subject_type)

    @subject_visible = Pundit.policy!(user, record.subject).show? if @subject_visible.nil?
    @subject_visible
  end

  def author?
    user.present? && record.author_id == user.id
  end

  def household_policy
    @household_policy ||= HouseholdPolicy.new(user, record.household)
  end
end
