# A dated photo of a subject: a plant, an equipment, or a task of the house (ADR 0016). Taken from the sheet of a task,
# it names that task and shows there with how to do it (the filter to unscrew); on a task of an element, it still
# belongs to the element, in its photos, like a comment (ADR 0026).
class Photo < ApplicationRecord
  SUBJECT_TYPES = %w[Plant Equipment Task].freeze
  # What the face of a plant or an equipment needs (#face, for its tile), loaded at once: the cover photo of a plant,
  # else the latest photo, with their images. Through a polymorphic subject, an equipment just has no cover photo.
  FACE_INCLUDES = {
    cover_photo: { image_attachment: :blob },
    photos: { image_attachment: :blob }
  }.freeze

  # The former plant_id, replaced by the subject; dropped later (RequireSubjectOfPhotos).
  self.ignored_columns += [ "plant_id" ]

  belongs_to :subject, polymorphic: true
  # The task it shows how to do; nil once that task is deleted (the photo stays on the element).
  belongs_to :task, optional: true
  has_many :analysis_photos, class_name: "PlantAnalysisPhoto", dependent: :destroy
  has_many :analysis_questions, class_name: "PlantAnalysisQuestion", dependent: :nullify
  has_many :comments, dependent: :nullify
  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 320, 320 ], preprocessed: true
    attachable.variant :large, resize_to_limit: [ 1600, 1600 ], preprocessed: true
  end

  validates :subject_type, inclusion: { in: SUBJECT_TYPES }
  validates :taken_at, presence: true, comparison: { less_than_or_equal_to: -> { Time.current }, message: :in_future }
  validates :image, presence: true
  validate :task_subject_must_be_of_the_house
  validate :task_must_be_of_the_subject

  def of?(record)
    subject_type == record.class.polymorphic_name && subject_id == record.id
  end

  private

  # A task of an element is never the subject: its photos belong to the element.
  def task_subject_must_be_of_the_house
    return unless subject.is_a?(Task) && subject.subject_type.present?

    errors.add(:subject, :invalid)
  end

  # A task of the house is its own subject; a task of an element names the element.
  def task_must_be_of_the_subject
    return if task.nil? || subject.nil?
    return if task.subject ? of?(task.subject) : task == subject

    errors.add(:task, :invalid)
  end
end
