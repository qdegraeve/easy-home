# A place in a household (ADR 0019): a person with a role, or, until an invitation is accepted, a place reserved for
# someone (no user yet). A reserved place gives no right and is counted nowhere. A guest sees the tasks of the subjects
# opened to them (GuestAccess), or all of them (guest_full_access), and the shopping list and the kitchen if given
# (guest_shopping_access, guest_kitchen_access), during their optional period; a read-only guest (guest_read_only,
# ADR 0024) does none of them and is notified of nothing.
class HouseholdMember < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :household
  has_one :invitation, dependent: :destroy
  has_many :guest_accesses, dependent: :delete_all
  # The address invited, while the place is reserved (ADR 0020).
  delegate :email, to: :invitation, allow_nil: true

  enum :role, { manager: "manager", member: "member", guest: "guest" }, validate: true

  normalizes :invitee_name, with: ->(name) { name.squish.presence }

  validates :user_id, uniqueness: { scope: :household_id }, allow_nil: true
  validates :user, presence: true, unless: :invitation
  validates :invitee_name, length: { maximum: 50 }
  validates :access_ends_on, comparison: { greater_than_or_equal_to: :access_starts_on },
                             allow_nil: true, if: :access_starts_on

  scope :joined, -> { where.not(user_id: nil) }
  scope :read_only, -> { guest.where(guest_read_only: true) }
  # The places whose tasks may be reminded to their person: followed, and not read only.
  scope :notified, -> { where(digest: true, guest_read_only: false) }
  # Reserved places whose link can still be used.
  scope :invited, -> { where(user_id: nil).joins(:invitation).merge(Invitation.usable) }
  # Guests whose period includes this day (no period: always).
  scope :guests_on, lambda { |date|
    guest.where(access_starts_on: [ nil, ..date ]).where(access_ends_on: [ nil, date.. ])
  }

  # The followed households of these users, those whose tasks may be reminded to them: notified, and for a guest
  # during their period with tasks opened (everything, or some subjects). { user_id => count }.
  def self.followed_counts(user_ids, date = Time.zone.today)
    guests_with_tasks = guests_on(date).where(guest_full_access: true)
      .or(guests_on(date).where(id: GuestAccess.select(:household_member_id)))
    notified.where(user_id: user_ids).merge(where.not(role: :guest).or(guests_with_tasks)).group(:user_id).count
  end

  def pending?
    user_id.nil?
  end

  def read_only?
    guest? && guest_read_only?
  end

  # The period of a guest: "upcoming", "over", or nil while it lasts (or without one).
  def access_period_state(date = Time.zone.today)
    return :upcoming if access_starts_on && date < access_starts_on
    :over if access_ends_on && date > access_ends_on
  end
end
