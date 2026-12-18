require "rails_helper"

RSpec.describe Members::SetGuestAccess do
  let(:household) { create(:household) }
  let(:guest) { create(:household_member, household:, role: :guest) }
  let(:ficus) { create(:plant, household:) }

  it "replaces the subjects opened, ignoring those of another household" do
    other = create(:plant)
    described_class.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}", "Household:#{household.id}" ] })

    described_class.new.call(member: guest, params: { subjects: [ "Plant:#{ficus.id}", "Plant:#{other.id}", "Bad:1" ] })

    expect(guest.guest_accesses.map(&:subject)).to eq([ ficus ])
  end

  it "opens a whole type, once, and closes it (ADR 0024); never the house tasks as a type" do
    described_class.new.call(member: guest, params: { subjects: [ "Plant:all", "Plant:all", "Household:all" ] })
    expect(guest.guest_accesses.pluck(:subject_type, :subject_id)).to eq([ [ "Plant", nil ] ])

    described_class.new.call(member: guest, params: { subjects: [ "Equipment:all" ] })
    expect(guest.guest_accesses.reload.pluck(:subject_type, :subject_id)).to eq([ [ "Equipment", nil ] ])
  end

  it "refuses a period that ends before it starts" do
    result = described_class.new.call(member: guest, params: { starts_on: "2026-12-20", ends_on: "2026-12-19" })

    expect(result.failure.first).to eq(:invalid)
    expect(guest.reload.access_starts_on).to be_nil
  end

  it "refuses an unreadable date instead of opening the access without end" do
    result = described_class.new.call(member: guest, params: { ends_on: "2026-02-30" })

    expect(result.failure.first).to eq(:invalid)
    expect(guest.reload.access_ends_on).to be_nil
  end

  it "gives the shopping list apart from everything else, and takes it back" do
    described_class.new.call(member: guest, params: { shopping_access: "1" })
    expect(guest.reload).to have_attributes(guest_shopping_access: true, guest_full_access: false)

    described_class.new.call(member: guest, params: { full_access: "1" })
    expect(guest.reload).to have_attributes(guest_shopping_access: false, guest_full_access: true)
  end

  it "gives the kitchen apart from everything else, and takes it back" do
    described_class.new.call(member: guest, params: { kitchen_access: "1" })
    expect(guest.reload).to have_attributes(guest_kitchen_access: true, guest_full_access: false)

    described_class.new.call(member: guest, params: { full_access: "1" })
    expect(guest.reload).to have_attributes(guest_kitchen_access: false, guest_full_access: true)
  end

  it "loses the accesses when the guest becomes a member" do
    create(:household_member, household:, role: :manager)
    described_class.new.call(
      member: guest,
      params: {
        full_access: "1",
        shopping_access: "1",
        kitchen_access: "1",
        read_only: "1",
        subjects: [ "Plant:#{ficus.id}" ]
      }
    )
    expect(guest.reload).to have_attributes(guest_full_access: true, guest_read_only: true)

    Members::ChangeRole.new.call(member: guest, role: "member")

    expect(guest.reload).to have_attributes(
      role: "member",
      guest_full_access: false,
      guest_read_only: false,
      guest_shopping_access: false,
      guest_kitchen_access: false
    )
    expect(guest.guest_accesses).to be_empty
  end
end
