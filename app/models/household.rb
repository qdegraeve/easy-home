class Household < ApplicationRecord
  has_many :infos, class_name: "HouseholdInfo", dependent: :destroy
  has_many :contacts, dependent: :destroy
  has_many :recipes, dependent: :destroy
  has_many :shopping_items, dependent: :delete_all
  has_many :shopping_products, dependent: :delete_all
  has_many :stores, dependent: :delete_all
  has_many :members, class_name: "HouseholdMember", dependent: :destroy
  has_many :invitations, through: :members
  # The tasks of the house opened to guests (ADR 0019).
  has_many :guest_accesses, as: :subject, dependent: :delete_all
  has_many :users, through: :members
  has_many :locations, dependent: :destroy
  has_many :plants, dependent: :destroy
  has_many :equipment, dependent: :destroy
  has_many :tasks, dependent: :destroy
  has_many :rainfalls, dependent: :delete_all
  has_many :places_usages, dependent: :delete_all

  validates :name, presence: true
  validates :time_zone, inclusion: { in: TZInfo::Timezone.all_identifiers }
  validates :altitude_m, numericality: { only_integer: true, in: -500..9000 }, allow_nil: true
  validates :latitude, numericality: { in: -90..90 }, allow_nil: true
  validates :longitude, numericality: { in: -180..180 }, allow_nil: true

  def located?
    latitude.present? && longitude.present?
  end
end
