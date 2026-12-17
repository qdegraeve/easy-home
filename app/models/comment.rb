# A dated remark of a person on a plant, an equipment, a task of the house or a recipe (its notes, ADR 0031), with an
# optional photo (not on a recipe, which has none) (ADR 0026).
# Written from the sheet of a task, it names that task: on a task of an element, the comment still belongs to the
# element (shown there "via" the task, and in the task sheet); a task of the house is its own subject. The photo is
# one of the subject's photos, so that it is also in its photos.
class Comment < ApplicationRecord
  SUBJECT_TYPES = [ "Plant", "Equipment", "Task", "Recipe" ].freeze
  BODY_MAX = 2_000

  belongs_to :household
  # Nil once the account is deleted ("Un ancien membre", ADR 0019).
  belongs_to :author, class_name: "User", optional: true
  belongs_to :subject, polymorphic: true
  # The task it was written from; nil once that task is deleted (the comment stays on the element).
  belongs_to :task, optional: true
  belongs_to :photo, optional: true

  # Authorization goes through the household: it never changes (ADR 0010).
  attr_readonly :household_id

  normalizes :body, with: ->(body) { body.strip }

  validates :subject_type, inclusion: { in: SUBJECT_TYPES }
  validates :body, presence: true, length: { maximum: BODY_MAX }
  validate :subject_must_belong_to_household
  validate :task_subject_must_be_of_the_house
  validate :task_must_be_of_the_subject
  validate :photo_must_be_of_the_subject

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # Written from a task of the element it belongs to: said "via <task>" in the element's comments.
  def via_task?
    task.present? && task != subject
  end

  private

  def subject_must_belong_to_household
    return if subject.nil? || subject.household_id == household_id

    errors.add(:subject, :invalid)
  end

  # A task of an element is never the subject: its comments belong to the element.
  def task_subject_must_be_of_the_house
    return unless subject.is_a?(Task) && subject.subject_type.present?

    errors.add(:subject, :invalid)
  end

  def task_must_be_of_the_subject
    return if task.nil? || task == subject || (task.subject_type == subject_type && task.subject_id == subject_id)

    errors.add(:task, :invalid)
  end

  def photo_must_be_of_the_subject
    return if photo.nil? || (subject && photo.of?(subject))

    errors.add(:photo, :invalid)
  end
end
