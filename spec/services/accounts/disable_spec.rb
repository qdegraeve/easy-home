require "rails_helper"

RSpec.describe Accounts::Disable do
  let(:admin) { create(:user, admin: true) }

  it "disables the account and ends its sessions, keeping its places (ADR 0025)" do
    member = create(:household_member)
    create(:session, user: member.user)

    expect(described_class.new.call(user: member.user, by: admin)).to be_success
    expect(member.user.reload).to be_disabled
    expect(member.user.sessions).to be_empty
    expect(member.reload).to be_present
  end

  it "never disables the admin's own account" do
    expect(described_class.new.call(user: admin, by: admin).failure.first).to eq(:self)
    expect(admin.reload).not_to be_disabled
  end
end
