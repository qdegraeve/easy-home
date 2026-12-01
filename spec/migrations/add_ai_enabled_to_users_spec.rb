require "rails_helper"
require Rails.root.join("db/migrate/20261130090000_add_ai_enabled_to_users")

# Data transformation (docs/tests.md): the AI stays on for the first account (the owner's), off for the others.
RSpec.describe AddAiEnabledToUsers do
  let(:migration) { described_class.new.tap { _1.verbose = false } }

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
