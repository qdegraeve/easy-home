require "administrate/base_dashboard"

# The accounts in the admin panel (ADR 0025): who they are, whether they are admin or may use the AI, and whether they
# are disabled. A new account is a sponsorship: only its e-mail is asked (Admin::UsersController#create).
class UserDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    email: Field::String,
    name: Field::String,
    admin: Field::Boolean,
    ai_enabled: Field::Boolean,
    disabled_at: Field::DateTime,
    households_count: Field::Number.with_options(getter: ->(field) { field.resource.households.size }),
    created_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[email name admin ai_enabled disabled_at].freeze
  SHOW_PAGE_ATTRIBUTES = %i[email name admin ai_enabled disabled_at households_count created_at].freeze
  FORM_ATTRIBUTES_NEW = %i[email].freeze
  FORM_ATTRIBUTES_EDIT = %i[admin ai_enabled].freeze
  FORM_ATTRIBUTES = FORM_ATTRIBUTES_EDIT
  COLLECTION_FILTERS = {}.freeze

  def display_resource(user)
    user.display_name
  end
end
