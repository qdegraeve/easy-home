class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :household_members, dependent: :destroy
  has_many :households, through: :household_members
  has_many :push_devices, through: :sessions

  DIGEST_MINUTES = (5 * 60..22 * 60).step(15).to_a.freeze

  # Not disabled from the admin panel (ADR 0025).
  scope :active, -> { where(disabled_at: nil) }

  normalizes :email, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(name) { name.squish.presence }

  validates :name, length: { maximum: 50 }
  # Checked whenever a password is set (ADR 0020): long, and not easy to guess (PasswordPolicy).
  validate :password_policy, if: -> { password }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :digest_minute, inclusion: { in: DIGEST_MINUTES }
  # What the morning digest lists: every task due, or only the ones that must not be missed (UX review #22).
  enum :digest_scope, { all: "all", critical: "critical" }, prefix: :digest, validate: true

  # Shown to the other members (ADR 0019): the first name, else the start of the email, up to the first dot or
  # underscore ("sam.dupont@…" gives "Sam").
  def display_name
    name || email.split(/[@._]/).compact_blank.first.upcase_first
  end

  def disabled?
    disabled_at.present?
  end

  # The time zone of the morning digest (ADR 0033): that of the first household it lists (HouseholdMember.notified);
  # the time zone of the application without any.
  def time_zone
    Household.where(id: household_members.notified.select(:household_id)).order(:name, :id).pick(:time_zone) ||
      Rails.application.config.time_zone
  end

  private

  def password_policy
    policy = PasswordPolicy.new(allowed: Rails.configuration.x.allowed_passwords || [])
    policy.errors(password, email:).each { |error| errors.add(:password, error, count: PasswordPolicy::MIN_LENGTH) }
  end
end
