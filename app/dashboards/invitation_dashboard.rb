require "administrate/base_dashboard"

# The sponsorships not used yet in the admin panel (ADR 0024, 0025): to send again or cancel.
class InvitationDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    email: Field::String,
    created_by: Field::String.with_options(getter: ->(field) { field.resource.created_by&.display_name }),
    expires_at: Field::DateTime,
    created_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[email created_by expires_at].freeze
  SHOW_PAGE_ATTRIBUTES = %i[email created_by created_at expires_at].freeze
  FORM_ATTRIBUTES = [].freeze
  COLLECTION_FILTERS = {}.freeze

  def display_resource(invitation)
    invitation.email
  end
end
