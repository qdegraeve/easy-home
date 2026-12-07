require "rails_helper"
require Rails.root.join("db/migrate/20261130090000_add_ai_enabled_to_users")

# Data transformation (docs/tests.md): the AI stays on for the first account (the owner's), off for the others.
RSpec.describe AddAiEnabledToUsers do
  let(:migration) { described_class.new.tap { _1.verbose = false } }

  # Down then up moves the column after the later ones (users.admin): the statements prepared meanwhile would no longer
  # match the table once the transaction rolls back. Cleared before the rollback.
  after { ActiveRecord::Base.connection.clear_cache! }

  it "allows the AI to the first account only" do
    owner = create(:user)
    other = create(:user)
    migration.down

    migration.up
    User.reset_column_information

    expect(owner.reload.ai_enabled).to be(true)
    expect(other.reload.ai_enabled).to be(false)
  end
end
