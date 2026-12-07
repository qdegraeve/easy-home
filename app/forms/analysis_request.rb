# What the user asks to analyse: one to five photos of the plant, chosen among its photos and/or taken in the form
# (new_photos, added to the plant's photos by Plants::RequestAnalysis), and an optional note for the gardener.
# Without any, the latest photo of the plant is analysed.
class AnalysisRequest
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :note, :string
  attr_accessor :plant
  attr_writer :photo_ids, :new_photos

  validates :note, length: { maximum: 1000 }
  validate :photos_must_be_chosen_among_the_plant_photos

  def self.model_name
    ActiveModel::Name.new(self, nil, "PlantAnalysis")
  end

  def photo_ids
    Array(@photo_ids).compact_blank.map(&:to_i).uniq
  end

  # Uploaded files, not saved yet (an empty file field sends a blank value).
  def new_photos
    Array(@new_photos).compact_blank
  end

  # The existing photos to analyse.
  def photos
    @photos ||=
      if photo_ids.any?
        plant.photos.where(id: photo_ids).to_a
      elsif new_photos.empty?
        plant.photos.limit(1).to_a
      else
        []
      end
  end

  private

  def photos_must_be_chosen_among_the_plant_photos
    count = photos.size + new_photos.size
    if photo_ids.any? && photos.size != photo_ids.size
      errors.add(:photo_ids, :invalid)
    elsif count.zero?
      errors.add(:photo_ids, :blank)
    elsif count > PlantAnalysis::MAX_PHOTOS
      errors.add(:photo_ids, :too_many, count: PlantAnalysis::MAX_PHOTOS)
    end
  end
end
