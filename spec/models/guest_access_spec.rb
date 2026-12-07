require "rails_helper"

RSpec.describe GuestAccess do
  let(:guest) { create(:household_member, role: :guest) }

  it "opens a whole type of the guest's household once, never the house tasks (ADR 0024)" do
    expect(guest.guest_accesses.create(subject_type: "Plant")).to be_persisted
    expect(guest.guest_accesses.create(subject_type: "Plant")).not_to be_valid
    expect(guest.guest_accesses.create(subject_type: "Household")).not_to be_valid
    expect { described_class.insert_all!([ { household_member_id: guest.id, subject_type: "Plant" } ]) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "refuses a subject of another household" do
    expect(guest.guest_accesses.create(subject: create(:plant))).not_to be_valid
  end
end
