# Where the household buys some of its articles ("Supermarché", "Pharmacie"), created as it goes
# (docs/conception/liste-de-courses.md, § 2). Deleting one puts its articles back in "N'importe où".
class Store < ApplicationRecord
  NAME_MAX = 30

  belongs_to :household
  has_many :shopping_items, dependent: nil # the foreign key sets them to "N'importe où"

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validate :name_unique_in_household

  scope :ordered, -> { order(Arel.sql("lower(name)"), :id) }

  private

  def name_unique_in_household
    return if name.blank?

    namesakes = Store.where(household_id:).where("lower(name) = ?", name.downcase).where.not(id:)
    errors.add(:name, :taken) if namesakes.exists?
  end
end
