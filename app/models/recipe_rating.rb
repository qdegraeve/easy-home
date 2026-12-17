# The opinion of a member on a recipe (ADR 0031): "Bof", "On aime" or "On adore", one per account (a unique index, so
# that two taps at once make one), changeable. It goes with the account (the database cascades): nobody is left to
# show it as theirs.
class RecipeRating < ApplicationRecord
  VALUES = { 0 => "bof", 1 => "like", 2 => "love" }.freeze

  belongs_to :recipe
  belongs_to :user

  validates :value, inclusion: { in: VALUES.keys }
end
