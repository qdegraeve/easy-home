# A comment as typed (ADR 0026): its text and an optional photo, checked before anything is stored.
class CommentForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :body, :string
  attr_accessor :photo

  validates :body, presence: true, length: { maximum: Comment::BODY_MAX }
  validate :photo_must_be_a_picture

  def self.model_name
    ActiveModel::Name.new(self, nil, "Comment")
  end

  private

  def photo_must_be_a_picture
    return if photo.blank?

    upload = PhotoUpload.new(file: photo)
    upload.errors.messages_for(:file).each { |message| errors.add(:photo, message) } unless upload.valid?
  end
end
