# A subject opened to a guest (ADR 0019): a plant, an equipment, or the household itself for the tasks of the house.
# Without subject_id, a whole type: all the plants (or equipment) of the guest's household, those added later included
# (ADR 0024). All its tasks, present and future, become visible to the guest during their period.
class GuestAccess < ApplicationRecord
  SUBJECT_TYPES = %w[Plant Equipment Household].freeze
  WHOLE_TYPES = %w[Plant Equipment].freeze

  belongs_to :household_member
  belongs_to :subject, polymorphic: true, optional: true

  validates :subject_type, inclusion: { in: SUBJECT_TYPES }
  validates :subject_type, inclusion: { in: WHOLE_TYPES }, if: :whole_type?
  validates :subject_id, uniqueness: { scope: %i[household_member_id subject_type] }
  validate :subject_of_the_household, unless: :whole_type?

  def whole_type?
    subject_id.nil?
  end

  private

  def subject_of_the_household
    household_id = subject.is_a?(Household) ? subject.id : subject&.household_id
    errors.add(:subject, :invalid) unless household_id && household_id == household_member&.household_id
  end
end
