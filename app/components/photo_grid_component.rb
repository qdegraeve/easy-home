# The photos of a subject (a plant, an equipment, a task) as a gallery (UX review, plant photo gallery): grouped by
# month, newest first, square tiles from edge to edge on a phone; the cover photo of a plant is marked. Each tile
# opens its photo. by_month: false for a few photos of reference (how to do a task), whose month says nothing.
#
#   render PhotoGridComponent.new(subject: @plant, photos: @photos)
class PhotoGridComponent < ApplicationComponent
  def initialize(subject:, photos:, by_month: true)
    @subject = subject
    @photos = photos
    @by_month = by_month
  end

  private

  attr_reader :subject, :photos, :by_month

  # [[first day of the month, photos of that month]], in the order of the photos (newest first); a single group
  # without a month when not by month.
  def months
    return { nil => photos } unless by_month

    photos.group_by { |photo| photo.taken_at.to_date.beginning_of_month }
  end

  def cover?(photo)
    photo.id == subject.try(:cover_photo_id)
  end

  def alt(photo)
    t(".alt", date: l(photo.taken_at.to_date, format: :day))
  end
end
