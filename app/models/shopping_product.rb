# An article the household has typed at least once (docs/conception/liste-de-courses.md, § 5): its last name, the
# last store and aisle chosen for it, how many times it was bought. Typed again, the article goes there by itself;
# the autocomplete proposes the most bought first.
class ShoppingProduct < ApplicationRecord
  # How many are sent with the list for the autocomplete: the most recently added.
  AUTOCOMPLETE_LIMIT = 1_000

  belongs_to :household
  # None: "N'importe où".
  belongs_to :store, optional: true

  validates :name, :key, :last_added_at, presence: true
  validates :key, uniqueness: { scope: :household_id }

  scope :for_autocomplete, -> { order(last_added_at: :desc).limit(AUTOCOMPLETE_LIMIT) }
end
