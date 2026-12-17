# A "faite le" of a recipe (ADR 0031): the day it was cooked, in the time zone of the household, and by whom. The day
# stays once the account is gone. The same member marking it twice the same day adds nothing.
class RecipeCooking < ApplicationRecord
  belongs_to :recipe
  # Nil once the account is deleted.
  belongs_to :cooked_by, class_name: "User", optional: true

  validates :cooked_on, presence: true
end
