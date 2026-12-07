# An article of the shopping list of a household (docs/conception/liste-de-courses.md): one list per household, an
# article only once in it (its key, the normalized name). Checked in the shop, then cleared by "Vider les cochés": a
# cleared line is kept for "Annuler" until the next clearing, and comes back when the article is typed again.
class ShoppingItem < ApplicationRecord
  NAME_MAX = 100
  QUANTITY_MAX = 30
  AISLE_MAX = 30

  belongs_to :household
  belongs_to :added_by, class_name: "User", optional: true
  belongs_to :checked_by, class_name: "User", optional: true
  # None: "N'importe où".
  belongs_to :store, optional: true

  normalizes :name, with: ->(name) { name.squish }
  normalizes :quantity, with: ->(quantity) { quantity.squish.presence }
  normalizes :aisle, with: ->(aisle) { aisle.squish.presence }

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :quantity, length: { maximum: QUANTITY_MAX }
  validates :aisle, length: { maximum: AISLE_MAX }
  validate :store_of_the_household
  validates :key, uniqueness: { scope: :household_id }

  scope :listed, -> { where(cleared_at: nil) }
  scope :to_buy, -> { listed.where(checked_at: nil) }
  scope :in_basket, -> { listed.where.not(checked_at: nil) }
  scope :cleared, -> { where.not(cleared_at: nil) }

  # The key follows the name: it says which article this is.
  def name=(value)
    super
    self.key = Shopping::NameKey.call(name)
  end

  def checked?
    checked_at.present?
  end

  private

  def store_of_the_household
    errors.add(:store, :invalid) if store && store.household_id != household_id
  end
end
