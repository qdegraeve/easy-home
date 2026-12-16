# A recipe of the household (ADR 0031, "Cuisine"). Everything is in clear: the ingredients and the steps are the text
# as typed, one per line. The source link is only ever http or https, as it ends up in a href.
class Recipe < ApplicationRecord
  belongs_to :household
  belongs_to :created_by, class_name: "User", optional: true
  # The notes of the household (ADR 0026), the opinions and the "faite le" go with the recipe.
  has_many :comments, -> { newest_first }, as: :subject, dependent: :destroy, inverse_of: :subject
  has_many :ratings, class_name: "RecipeRating", dependent: :destroy
  has_many :cookings, class_name: "RecipeCooking", dependent: :destroy

  COURSES = [ "starter", "main", "dessert", "snack", "apero" ].freeze
  DIFFICULTIES = [ "easy", "medium", "hard" ].freeze
  NAME_MAX = 100
  MINUTES_MAX = 1_440
  SERVINGS_RANGE = (1..50)
  INGREDIENTS_MAX = 5_000
  STEPS_MAX = 10_000
  GOOD_TO_KNOW_MAX = 5_000
  SOURCE_MAX = 300
  SOURCE_URL_MAX = 500

  normalizes :name, with: ->(value) { value.strip }
  normalizes :ingredients, :steps, :good_to_know, :source, :source_url, with: ->(value) { value.strip.presence }

  # A cleared time field is no time: numericality reads the raw value, so a normalizer would not do.
  before_validation :clear_blank_times

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :course, inclusion: { in: COURSES }
  validates :difficulty, inclusion: { in: DIFFICULTIES }
  validates :prep_minutes, :cook_minutes, numericality: { only_integer: true, in: 0..MINUTES_MAX }
  validates :servings, numericality: { only_integer: true, in: SERVINGS_RANGE }
  validates :ingredients, length: { maximum: INGREDIENTS_MAX }
  validates :steps, length: { maximum: STEPS_MAX }
  validates :good_to_know, length: { maximum: GOOD_TO_KNOW_MAX }
  validates :source, length: { maximum: SOURCE_MAX }
  validates :source_url, length: { maximum: SOURCE_URL_MAX }
  validate :source_url_is_web_address

  # The day it was last cooked: read from RecipeStatsQuery when the recipe comes from it, else from its cookings.
  def last_cooked_on
    has_attribute?(:last_cooked_on) ? self[:last_cooked_on] : cookings.maximum(:cooked_on)
  end

  # The figures RecipeStatsQuery adds to the recipes of the list.
  def average_rating
    self[:average_rating]
  end

  def loved_count
    self[:loved_count].to_i
  end

  def notes_count
    self[:notes_count].to_i
  end

  # A recipe is never archived: its notes are always open.
  def archived?
    false
  end

  def total_minutes
    prep_minutes + cook_minutes
  end

  # One entry per non-blank line of the typed text.
  def ingredient_lines
    non_blank_lines(ingredients)
  end

  # The same lines, read (Recipes::IngredientLine): same order, so that an index means the same line in both.
  def parsed_ingredient_lines
    ingredient_lines.map { |line| Recipes::IngredientLine.parse(line) }
  end

  # The number of people asked in an address: whole and within the limits, else the recipe's own.
  def servings_from(value)
    return servings unless value.to_s.match?(/\A\d+\z/)

    value.to_i.clamp(SERVINGS_RANGE.min, SERVINGS_RANGE.max)
  end

  # "Faite aujourd'hui" by a member: once a day for each (unique index), so a second time changes nothing.
  def mark_cooked_by!(user)
    cookings.create_or_find_by!(cooked_by: user, cooked_on: Time.zone.today)
  end

  def step_lines
    non_blank_lines(steps)
  end

  private

  def clear_blank_times
    self.prep_minutes = 0 if prep_minutes.nil?
    self.cook_minutes = 0 if cook_minutes.nil?
  end

  def non_blank_lines(text)
    text.to_s.lines.map(&:strip).compact_blank
  end

  def source_url_is_web_address
    return if source_url.blank?

    uri = URI.parse(source_url)
    errors.add(:source_url, :not_a_web_address) unless uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    errors.add(:source_url, :not_a_web_address)
  end
end
