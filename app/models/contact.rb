# A useful address of the household (ADR 0029, "Adresses"): a doctor, a plumber, a restaurant, a shop. Everything is in
# clear: a phone number is not a secret. The link is only ever http or https, as it ends up in a href.
class Contact < ApplicationRecord
  belongs_to :household

  NAME_MAX = 100
  PHONE_MAX = 30
  ADDRESS_MAX = 300
  URL_MAX = 500
  NOTES_MAX = 1_000

  normalizes :phone, :address, :url, :notes, with: ->(value) { value.strip.presence }

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :category, inclusion: { in: ->(_) { Catalogue.contact_category_keys } }
  validates :phone, length: { maximum: PHONE_MAX }
  validates :address, length: { maximum: ADDRESS_MAX }
  validates :url, length: { maximum: URL_MAX }
  validates :notes, length: { maximum: NOTES_MAX }
  validate :url_is_web_address

  # Its category in the catalogue; "other" for a key no longer there (the list and the form keep working).
  def category_info
    Catalogue.contact_category(category) || Catalogue.contact_category("other")
  end

  def restaurant?
    category == "restaurants"
  end

  # What a "tel:" link dials: the number without its spaces, dots and dashes.
  def dialable_phone
    phone.to_s.gsub(/[\s.\-()]/, "")
  end

  # The first line of "À savoir", shown under the name in the list.
  def notes_summary
    notes.to_s.lines.first.to_s.strip
  end

  private

  def url_is_web_address
    return if url.blank?

    uri = URI.parse(url)
    errors.add(:url, :not_a_web_address) unless uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    errors.add(:url, :not_a_web_address)
  end
end
